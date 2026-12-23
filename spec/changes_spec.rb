# frozen_string_literal: true

require 'spec_helper'
require_relative '../libraries/fs'

describe FilesystemMod do
  let(:helper) { Object.new.extend(FilesystemMod) }
  before do
    allow(File).to receive(:readlines).and_call_original
    allow(File).to receive(:readlines).with('/proc/mounts').and_return(['/dev/x / ext4 rw 0 0', '/dev/y /mnt/space\040here ext4 rw 0 0'])
  end

  it 'recognises the root mount' do
    expect(helper.mounted?(mountpoint: '/')).to be true
  end

  it 'decodes kernel path escapes' do
    expect(helper.mounted?(device: '/dev/y', mountpoint: '/mnt/space here/')).to be true
  end
end

describe 'bulk actions' do
  platform 'ubuntu', '24.04'
  step_into :filesystem_create_all_from_key

  recipe do
    filesystem_create_all_from_key 'data' do
      filesystems(
        image: { device: '/dev/loop1', sparse: false, filesystem_tools: {}, device_timeout: 5 },
        readonly: { device: '/dev/ro', mount: '/ro', nomkfs: true, nomount: true },
        volatile: { device: '/dev/tmp', mount: '/tmp/data', nomkfs: true, noenable: true },
        inactive: { device: '/dev/test', mount: '/disabled', noenable: true, nomount: true, nomkfs: true }
      )
    end
  end

  it { is_expected.to create_filesystem('image').with(device: '/dev/loop1', sparse: false, filesystem_tools: {}, device_timeout: 5) }
  it 'composes independent switches' do
    expect(chef_run.find_resource(:filesystem, 'readonly').action).to eq([:enable])
    expect(chef_run.find_resource(:filesystem, 'volatile').action).to eq([:mount])
    expect(chef_run.find_resource(:filesystem, 'inactive').action).to eq([:nothing])
  end
end

describe 'mount controls' do
  platform 'ubuntu', '24.04'
  step_into :filesystem

  context 'with a mapper device' do
    recipe do
      filesystem 'data-set' do
        vg 'my-vg'
        mount '/srv/archive'
        options %w(ro noexec)
        mount_point_mode '0750'
        action :enable
      end
    end

    it { is_expected.to enable_mount('/srv/archive').with(device: '/dev/mapper/my--vg-data--set', options: %w(ro noexec)) }
    it { is_expected.to create_directory('Mount point for /srv/archive').with(mode: '0750') }
  end

  context 'when detaching storage' do
    recipe do
      filesystem 'old' do
        mount '/srv/old'
        device '/dev/old'
        action [:umount, :disable]
      end
    end

    it { is_expected.to umount_mount('/srv/old') }
    it { is_expected.to disable_mount('/srv/old') }
  end

  context 'for remote shares' do
    recipe do
      filesystem 'remote' do
        fstype 'nfs'
        device 'server:/exports'
        package 'nfs-common'
      end
    end
    it 'installs dependencies without probing the share' do
      expect_any_instance_of(Chef::Provider).not_to receive(:shell_out).with(/mount server:/)
      is_expected.to install_package('nfs-common')
    end
  end
end
