require_relative 'refs'

module LicenseDownloader

  module Git

    module Tags

      MASTER_OR_MAIN = [ 'master', 'main' ]

      def get_name_strings(repo_name, name)
        [ name, "#{repo_name}-#{name}" ]
      end

      def get_version_strings(version)
        [ version, "v#{version}" ]
      end

      def search_pattern(tags, repo_name, name, version, top_level)
        versions = get_version_strings(version)

        tag_name_candidates = get_name_strings(repo_name, name)
          .product(versions)
          .map { |(n, v)| "#{n}-#{v}" }

        # Top level crate version tag string
        # may be constructed by just only version number.
        # Here adding them to candidates.
        tag_name_candidates.concat(versions) if top_level

        tags.select { |t| tag_name_candidates.include?(t[:name]) }
      end

      def self.search_tags(url, repo_name, name, version)

        refs = Git::Refs::get_refs(url)
        tags = refs.select { |r| r[:type] == :tag }
        branches = refs
          .select { |r| r[:type] == :branch }
          .select { |r| MASTER_OR_MAIN.include?(r[:name]) }

        tags = if repo_name == name
          search_pattern(tags, repo_name, name, version, true)
        else
          search_pattern(tags, repo_name, name, version, false)
        end

        tags + branches
      end

      module_function :get_name_strings, :get_version_strings, :search_pattern

    end
  end
end
