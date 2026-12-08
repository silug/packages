# frozen_string_literal: true

# Evaluates a Puppetfile, recording each `mod` and the `moduledir` it's under.
class PinnedPuppetfile
  # Where simp-core's Puppetfiles put the Puppet modules
  MODULE_DIR = 'src/puppet/modules'

  attr_reader :modules

  def initialize(path)
    @modules = []
    @moduledir = nil
    instance_eval(File.read(path), path)
  end

  def forge(*); end

  def moduledir(dir)
    @moduledir = dir
  end

  def mod(name, opts = {})
    @modules << opts.merge(name: name, moduledir: @moduledir)
  end

  # A third-party module is a Puppet module whose author (the part of its
  # name before the first '-') isn't `simp`.
  def self.third_party?(mod)
    mod[:moduledir] == MODULE_DIR && mod[:name].split('-', 2).first != 'simp'
  end

  # The name of the module's https://github.com/simp/<repo> repository
  def self.repo(mod)
    repo = mod[:git].to_s[%r{\Ahttps://github\.com/simp/([^/]+?)(?:\.git)?/?\z}, 1]
    raise "#{mod[:name]}: :git isn't a github.com/simp repository: #{mod[:git].inspect}" unless repo

    repo
  end
end
