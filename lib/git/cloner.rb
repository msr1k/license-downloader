require 'tmpdir'

module LicenseDownloader

  module Git

    module Cloner

      def _clone(repo_url, commit)
        stdout, stderr, status = Open3
          .capture3(
            'git',
            'clone',
            '--filter=blob:none',
            '--no-checkout',
            repo_url,
            '.'
          )
        return [ false, "CouldNotClone" ] unless status.success?

        stdout, stderr, status = Open3
          .capture3(
            'git',
            'fetch',
            '--depth',
            '1',
            'origin', commit
          )
        return [ false, "CouldNotFetch" ] unless status.success?

        stdout, stderr, status = Open3.capture3(
            'git',
            'checkout',
            commit
          )
        return [ false, "CouldNotCheckout" ] unless status.success?

        [ true, nil ]
      end

      def self.clone_with(repo_url, commit, &block)
        Dir.mktmpdir do |dir|
          Dir.chdir(dir) do
            ret, val = _clone(repo_url, commit)
            unless ret
              raise "Could not clone repository (url: #{repo_url}, commit: #{commit}, err: #{val})"
            end
            block.call(dir)
          end
        end
      end

      module_function :_clone

    end
  end
end
