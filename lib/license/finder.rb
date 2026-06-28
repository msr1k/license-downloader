require_relative 'type'
require_relative 'selector'

module LicenseDownloader

  module License

    module Finder

      DEFAULT_LICENSE_PATTERN = /#{License::Type::DEFAULT.join('|')}/

      def self.license_find(target_dir)
        Dir.glob("#{target_dir}/**/*", File::FNM_CASEFOLD).select do |path|
          # File.file?(path) && File.basename(path).include?("LICENSE")
          File.file?(path) && File.basename(path).match(DEFAULT_LICENSE_PATTERN)
        end
      end

    end

  end

end
