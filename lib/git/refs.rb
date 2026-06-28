require 'open3'

module LicenseDownloader

  module Git

    module Refs

      def reduce_ref_lines(lines)

        unwanted = lines
          .select do |l|
            l.end_with?('^{}')
          end.map do |l|
            l.sub(/\^{}$/, '')
          end.map do |l|
            l.sub(/^\h+\s+/, '')
          end

        lines = lines.reject do |l|
          unwanted.find { |u| l.end_with?(u) }
        end

        lines
      end

      def normalize_refs(refs)
        m = /^refs\/(.*?)\/(.*)$/.match(refs)
        return nil unless m

        type = case m[1].to_s
        when 'heads' then :branch
        when 'tags'  then :tag
        else return nil
        end

        name = m[2].to_s
        m = /^(.*)\^{}$/.match(name) 
        name, attr = if m
          [ m[1].to_s, :peel ]
        else
          [ name, :obj ]
        end

        [ type, name, attr ]
      end

      def self.get_refs(url)
        stdout, status = Open3.capture2('git', 'ls-remote', '--heads', '--tags', url)
        raise "Could not get git tag information (url: #{url})" unless status.success?

        lines = reduce_ref_lines(stdout.each_line.map { |l| l.chomp })
        lines.map do |l|
          hash, refs = l.split(/\s+/)
          type, name, attr = normalize_refs(refs)

          {
            hash: hash,
            type: type,
            name: name,
            # attr: attr, # attr は不要とした
          }
        end
      end

      module_function :reduce_ref_lines, :normalize_refs

    end
  end
end
