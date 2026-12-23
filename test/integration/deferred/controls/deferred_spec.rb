# frozen_string_literal: true

describe directory('/srv/pending') do
  it { should exist }
  its('mode') { should cmp '0750' }
end

describe directory('/srv/inactive') do
  it { should_not exist }
end

describe file('/etc/fstab') do
  its('content') { should_not include '/srv/pending' }
end
