# frozen_string_literal: true

require 'pathname'
require 'chef/mixin/shell_out'

module FilesystemMod
  include Chef::Mixin::ShellOut

  MOUNT_EX_FAIL = 32 unless const_defined?(:MOUNT_EX_FAIL)
  MOUNT_EX_BUSY = 1 unless const_defined?(:MOUNT_EX_BUSY)
  NET_FS_TYPES = %w(nfs nfs4 cifs smp nbd).freeze unless const_defined?(:NET_FS_TYPES)
  NFS_TYPES = %w(nfs nfs4).freeze unless const_defined?(:NFS_TYPES)
  DEFAULT_FILESYSTEM_TOOLS = {
    'ext2' => { 'package' => 'e2fsprogs', 'forceopt' => '-F' },
    'ext3' => { 'package' => 'e2fsprogs', 'forceopt' => '-F' },
    'ext4' => { 'package' => 'e2fsprogs', 'forceopt' => '-F' },
    'xfs' => { 'package' => 'xfsprogs', 'forceopt' => '-f' },
    'btrfs' => { 'package' => 'btrfs-progs', 'forceopt' => '-f' },
  }.freeze unless const_defined?(:DEFAULT_FILESYSTEM_TOOLS)

  def canonical_path(path)
    File.exist?(path) && File.realpath(path) || path
  end

  def mount_fields
    File.readlines('/proc/mounts').map do |row|
      row.split.map { |value| value.gsub(/\\([0-7]{3})/) { Regexp.last_match(1).oct.chr } }
    end
  end

  def normalized_mount(path)
    path.sub(%r{(?<=.)/+$}, '')
  end

  # Check to determine if a device is mounted.
  def mounted?(params = {})
    params.is_a?(String) && params = { device: params } # backward compatibility

    mounts = mount_fields.map do |field|
      {
        device: field.first.start_with?('/dev/') && canonical_path(field.first) || field.first,
        mountpoint: field[1],
      }
    end

    if params.key?(:device) && params.key?(:mountpoint)
      mounts.any? do |mount|
        mount[:device] == canonical_path(params[:device]) &&
          mount[:mountpoint] == normalized_mount(params[:mountpoint])
      end
    elsif params.key?(:device)
      mounts.any? { |mount| mount[:device] == canonical_path(params[:device]) }
    elsif params.key?(:mountpoint)
      mounts.any? { |mount| mount[:mountpoint] == normalized_mount(params[:mountpoint]) }
    else
      raise 'Invalid parameters passed to method "mounted?"'
    end
  end

  # Check to determine if the mount is frozen.
  # There is no really good way to determine if a file system is frozen.
  # Trying to remount the file system will return a FAIL or BUSY, we need to test for both but the results can be misleading
  def filesystem_frozen?(mount_loc)
    fields = mount_fields.detect { |field| field[1] == normalized_mount(mount_loc) }
    raise "#{mount_loc} not mounted" unless fields
    stat = shell_out('mount', '-o', "remount,#{fields[3]}", mount_loc)
    [MOUNT_EX_FAIL, MOUNT_EX_BUSY].include?(stat.exitstatus) || false
  end

  # Check if provided filesystem type is netfs
  def netfs?(fstype)
    NET_FS_TYPES.include? fstype
  end
end
