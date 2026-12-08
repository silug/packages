#!/usr/bin/env ruby
# frozen_string_literal: true

# Print the third-party modules pinned in simp-core's Puppetfile.pinned as a
# JSON array, for the matrix in .github/workflows/release_third_party_rpms.yml.
#
# A third-party module is one under `moduledir 'src/puppet/modules'` whose
# author (the part of its name before the first '-') isn't `simp`, mirrored at
# https://github.com/simp/<repo> and pinned with `:tag` or `:ref`.
#
# Each entry has the module's `name`, its mirror `repo`, the `ref` to check
# out, and its pinned `tag`. A module pinned with `:ref` has no `tag`; the
# workflow resolves its `ref` to a commit.
#
# Usage: third_party_rpm_matrix.rb [PUPPETFILE] [MODULE ...]
#
# With MODULE names, print only those, and fail if any of them isn't a pinned
# third-party module.

require 'json'
require_relative 'pinned_puppetfile'

puppetfile = ARGV.shift || 'Puppetfile.pinned'
wanted = ARGV.flat_map { |arg| arg.split(%r{[\s,]+}) }.reject(&:empty?)

third_party = PinnedPuppetfile.new(puppetfile).modules.filter_map do |m|
  next unless PinnedPuppetfile.third_party?(m)

  repo = PinnedPuppetfile.repo(m)
  raise "#{m[:name]}: pinned without :tag or :ref" unless m[:tag] || m[:ref]

  if m[:tag]
    { 'name' => m[:name], 'repo' => repo, 'ref' => "refs/tags/#{m[:tag]}", 'tag' => m[:tag] }
  else
    { 'name' => m[:name], 'repo' => repo, 'ref' => m[:ref], 'tag' => nil }
  end
end

unless wanted.empty?
  unknown = wanted - third_party.map { |m| m['name'] }
  raise "Not a third-party module in #{puppetfile}: #{unknown.join(', ')}" unless unknown.empty?

  third_party.select! { |m| wanted.include?(m['name']) }
end

raise "No third-party modules found in #{puppetfile}" if third_party.empty?

puts JSON.generate(third_party)
