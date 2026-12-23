# frozen_string_literal: true

filesystem_create_all_from_key 'deferred' do
  filesystems(
    pending: {
      device: '/dev/chef-unavailable-device',
      device_defer: true,
      mount: '/srv/pending',
      mount_point_mode: '0750',
      nomkfs: true,
      nomount: true,
    },
    inactive: {
      device: '/dev/chef-unavailable-device',
      mount: '/srv/inactive',
      nomkfs: true,
      noenable: true,
      nomount: true,
    }
  )
end
