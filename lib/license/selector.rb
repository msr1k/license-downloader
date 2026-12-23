require_relative 'type'
require_relative 'finder'

module LicenseDownloader

  module License

    module Select

      def _select(candidates, repo_name, name, license_type, top_level, target_dir = '.')

        name_candidates = license_type.dup.concat(License::Type::DEFAULT)

        candidates = candidates.map do |c|
          {
            file: c,
            score: 10000,
          }
        end

        candidates.map do |c|
          relative_path = './' + c[:file].delete_prefix("#{target_dir.chomp('/')}/")
          name_candidates.find.with_index do |n, i|
            if relative_path.include?(n)
              c[:score] += 100 - i
              true
            end
          end
          c
        end

        candidates.map do |c|
          relative_path = './' + c[:file].delete_prefix("#{target_dir.chomp('/')}/")
          if relative_path.match(/#{name}/)
            c[:score] += 1000
          end
          c
        end

        if top_level
          # 浅い階層にいるものスコアが相対的に高いスコアになるようにする
          candidates.map do |c|
            relative_path = './' + c[:file].delete_prefix("#{target_dir.chomp('/')}/")
            size = relative_path.split('/').size
            c[:score] -= size * 10000
            c
          end
        end

        selected = candidates.max_by { |c| c[:score] }

        {
          selected: selected[:file],
          candidates: candidates,
        }
      end


      def self.license_select(target_dir, repo_name, name, license_type, top_level)
        candidates = License::Finder::license_find(target_dir)
        _select(candidates, repo_name, name, license_type, top_level, target_dir)
      end

      module_function :_select
    end
  end
end
