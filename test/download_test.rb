require 'minitest/autorun'
require 'timeout'
require 'pathname'
require_relative '../lib/license-downloader'

class DownloadTest < Minitest::Test
  def setup
    @tmp = Dir.mktmpdir('license-downloader-test')
    @repo = File.join(@tmp, 'example')
    FileUtils.mkdir_p(File.join(@repo, 'nested'))
    File.write(File.join(@repo, 'LICENSE-MIT'), 'root license')
    File.write(File.join(@repo, 'nested', 'LICENSE-MIT'), 'nested license')
    git('init', @repo)
    git('-C', @repo, 'add', '.')
    git('-C', @repo, '-c', 'user.name=Test', '-c', 'user.email=test@example.com',
        'commit', '-m', 'fixture')
    git('-C', @repo, 'tag', 'v1.0.0')
  end

  def teardown
    FileUtils.remove_entry(@tmp)
  end

  def test_parallel_downloads_preserve_cwd_and_relative_reports
    cwd = Dir.pwd
    # A relative destination must remain relative to the caller, even while cloning.
    output = Pathname.new(File.join(@tmp, 'output')).relative_path_from(Pathname.new(cwd)).to_s
    threads = []
    Dir.stub(:chdir, ->(*) { raise 'process working directory must not change' }) do
      threads = 2.times.map do |i|
        Thread.new do
          LicenseDownloader.download(@repo, 'example', '1.0.0',
                                     LicenseDownloader::License::Type::MIT, "#{output}/#{i}")
        end
      end
      threads.each_with_index do |thread, i|
        result = thread.value
        assert result[:result]
        assert_equal './LICENSE-MIT', result[:src]
        assert_equal "#{output}/#{i}/example-1.0.0-LICENSE-MIT", result[:dst]
        assert_equal 'root license', File.read(result[:dst])
        candidates = result[:attempts].first[:candidates]
        assert_equal ['./LICENSE-MIT', './nested/LICENSE-MIT'], candidates.map { |c| c[:file] }.sort
        assert_equal(-9900, candidates.find { |c| c[:file] == './LICENSE-MIT' }[:score])
      end
    end
    assert_equal cwd, Dir.pwd
  ensure
    threads.each(&:join)
  end

  def test_clone_callbacks_overlap_without_changing_cwd
    cwd = Dir.pwd
    ready = Queue.new
    release = Queue.new
    threads = 2.times.map do
      Thread.new do
        LicenseDownloader::Git::Cloner.clone_with(@repo, 'v1.0.0') do |dir|
          ready << [dir, Dir.pwd, File.read(File.join(dir, 'LICENSE-MIT'))]
          release.pop
          :done
        end
      end
    end
    observations = Timeout.timeout(10) { 2.times.map { ready.pop } }
    assert_equal 2, observations.map(&:first).uniq.size
    observations.each do |dir, observed_cwd, content|
      assert_equal cwd, observed_cwd
      assert_equal 'root license', content
      assert Dir.exist?(dir)
    end
    2.times { release << true }
    assert_equal [:done, :done], threads.map(&:value)
    observations.each { |dir, _, _| refute Dir.exist?(dir) }
  ensure
    threads.each { |thread| thread.kill if thread.alive? }
    threads.each(&:join)
  end

  def test_callback_exception_cleans_up_clone
    cwd = Dir.pwd
    cloned_dir = nil
    error = assert_raises(RuntimeError) do
      LicenseDownloader::Git::Cloner.clone_with(@repo, 'v1.0.0') do |dir|
        cloned_dir = dir
        raise 'callback failure'
      end
    end
    assert_equal 'callback failure', error.message
    refute Dir.exist?(cloned_dir)
    assert_equal cwd, Dir.pwd
  end

  private

  def git(*args)
    stdout, stderr, status = Open3.capture3('git', *args)
    raise "git failed: #{stdout}#{stderr}" unless status.success?
  end
end
