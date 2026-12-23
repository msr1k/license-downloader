require 'tmpdir'
require 'open3'

module LicenseDownloader

  module Git

    module Cloner

      def _clone(repo_url, commit, dir)
        stdout, stderr, status = Open3
          .capture3(
            'git',
            'clone',
            '--filter=blob:none',
            '--no-checkout',
            repo_url,
            dir
          )
        return [ false, "CouldNotClone" ] unless status.success?

        stdout, stderr, status = Open3
          .capture3(
            'git',
            '-C', dir,
            'fetch',
            '--depth',
            '1',
            'origin', commit
          )
        return [ false, "CouldNotFetch" ] unless status.success?

        stdout, stderr, status = Open3.capture3(
            'git',
            '-C', dir,
            'checkout',
            commit
          )
        return [ false, "CouldNotCheckout" ] unless status.success?

        [ true, nil ]
      end

      def self.clone_with(repo_url, commit, &block)
        Dir.mktmpdir do |dir|
          ret, val = _clone(repo_url, commit, dir)
          unless ret
            raise "Could not clone repository (url: #{repo_url}, commit: #{commit}, err: #{val})"
          end
          block.call(dir)
        end
      end

      module_function :_clone

    end
  end
end
