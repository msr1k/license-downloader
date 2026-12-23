require 'fileutils'

require_relative 'git/refs'
require_relative 'git/tags'

require_relative 'git/cloner'

require_relative 'license/type'
require_relative 'license/selector'

module LicenseDownloader

  VERSION = '0.1.0'

  def normalize_version(version)
    m = /(\d+)\.(\d+)\.(\d+)/.match(version)
    raise "Could not normalize version string (from: #{version})" unless m

    "#{m[1]}.#{m[2]}.#{m[3]}"
  end

  def get_repo_name_from_url(url)
    m = /^.*\/(.*)\.git/.match(url)
    return m[1].to_s if m

    m = /^.*\/(.*)/.match(url)
    return m[1].to_s if m

    raise "Coult not get repository name (from: #{url})"
  end


  def self.download(url, name, version, type, out_dir)

    out_dir_abs = File.expand_path(out_dir)
    filename = "#{name}-#{version}-#{type[0]}"
    dst = "#{out_dir}/#{filename}"

    repo_name = get_repo_name_from_url(url)
    version   = normalize_version(version)

    # get relevant tags from given arguments
    tags = Git::Tags::search_tags(url, repo_name, name, version)
    return "There are no tags and no branchs main/master" if tags.empty?

    # judge top level crate or not
    top_level = repo_name == name

    obj = {
      result: false,
      src: nil,
      dst: nil,
      tags: tags,
      attempts: []
    }

    for tag in tags
      # select and copy licenses
      result = Git::Cloner::clone_with(url, tag[:hash]) do |dir|
        result = License::Select::license_select(
          dir,
          repo_name,
          name,
          type,
          top_level
        )
        raise "Unexpectedly license selection returns nil" unless result

        if result[:selected]
          FileUtils.mkdir_p(out_dir_abs)
          FileUtils.cp_r(result[:selected], "#{out_dir_abs}/#{filename}", dereference_root: true)
          result[:selected] = './' + result[:selected].delete_prefix("#{dir}/")
        end

        result[:candidates].each do |candidate|
          candidate[:file] = './' + candidate[:file].delete_prefix("#{dir}/")
        end

        result
      end

      unless result
        # 結果の取れなかった attempt だったことを記録
        obj[:attempts].push({
          tag: tag,
          result: nil,
          src: nil,
          dst: nil,
          candidates: nil,
        })
        next nil
      end

      unless result[:selected]
        # 特に収穫のなかった attempt だったことを記録
        obj[:attempts].push({
          tag: tag,
          result: false,
          src: nil,
          dst: nil,
          candidates: result[:candidates],
        })
        next nil
      end

      # うまくいった結果をトップレベルに登録し
      # attempt としての記録も残し抜ける
      obj[:tag] = tag
      obj[:result] = true
      obj[:src] = result[:selected]
      obj[:dst] = dst

      obj[:attempts].push({
        tag: tag,
        result: true,
        src: result[:selected],
        dst: dst,
        candidates: result[:candidates],
      })

      return obj
    end

    obj
  end

  def self.report(out, result, n = 0)

    s = " " * n

    report_tags = lambda do |tags|
      if tags
        out.puts "#{s}- tag candidates"
        if tags.empty?
          out.puts "#{s}    - none"
        else
          tags.each { |t| out.puts "#{s}    - #{t}" }
        end
      end
    end

    report_candidates = lambda do |candidates|
      if candidates
        out.puts "#{s}- candidates"
        if candidates.empty?
          out.puts "#{s}    - none"
        else
          candidates.each { |c| out.puts "#{s}    - #{c}" }
        end
      end
    end

    report_attempts = lambda do |attempts|
      if attempts
        out.puts "#{s}- attempts"
        if attempts.empty?
          out.puts "#{s}    - none"
        else
          attempts.each { |a| report(out, a, n + 4) }
        end
      end
    end

    if !result
      out.puts 'not found'

    else
      tag = result[:tag]
      out.puts "#{s}- tag: #{tag[:name]} (#{tag[:type]})"
      out.puts "#{s}- result: #{result[:result]}"
      out.puts "#{s}- src: #{result[:src]}"
      out.puts "#{s}- dst: #{result[:dst]}"
      report_tags.call(result[:tags])
      report_attempts.call(result[:attempts])
      report_candidates.call(result[:candidates])

    end

    out.puts
  end

  module_function :get_repo_name_from_url, :normalize_version
end

if __FILE__ == $0

  TARGET= 'https://github.com/msr1k/git-wire.git'

  puts "======================="
  puts "git-wire v1.5.0"
  puts "-----------------------"
  LicenseDownloader::report $stdout, LicenseDownloader::download(
    TARGET,
    "git-wire",
    "v1.5.0",
    LicenseDownloader::License::Type::MIT,
    'licenses'
  )

  puts "======================="
  puts "git-wire v2.0.0 (not released)"
  puts "-----------------------"
  LicenseDownloader::report $stdout, LicenseDownloader::download(
    TARGET,
    "git-wire",
    "v2.0.0",
    LicenseDownloader::License::Type::MIT,
    'licenses'
  )

end
