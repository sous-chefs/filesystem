# frozen_string_literal: true
#
# Cookbook:: filesystem
# Resource:: create_all_from_key
#
# Copyright:: 2013-2017, Alex Trull
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

# We default to creating all filesystems found in the key
provides :filesystem_create_all_from_key
unified_mode true

property :filesystems, Hash, default: lazy { node[name] || {} }

action :create do
  filesystems_to_be_created = new_resource.filesystems

  # For reach filesystem we want to make, we enter the main creation loop of calling the default filesystem provider.
  filesystems_to_be_created.each_key do |label|
    fs = filesystems_to_be_created[label].transform_keys(&:to_s)
    actions = []
    actions << :create unless fs['nomkfs']
    actions << :enable if fs['mount'] && !fs['noenable']
    actions << :mount if fs['mount'] && !fs['nomount']
    actions << :nothing if actions.empty?

    # We pass all possible options to the custom resource that creates, enables and mounts filesystems.
    filesystem label.to_s do
      label fs['label'] if fs['label']
      device fs['device'] if fs['device']
      vg fs['vg'] if fs['vg']
      file fs['file'] if fs['file']
      uuid fs['uuid'] if fs['uuid']
      fstype fs['fstype'] if fs['fstype']
      mkfs_options fs['mkfs_options'] if fs['mkfs_options']
      recipe fs['recipe'] if fs['recipe']
      package fs['package'] if fs['package']
      device_defer fs['device_defer'] if fs.key?('device_defer')
      sparse fs['sparse'] if fs.key?('sparse')
      device_timeout fs['device_timeout'] if fs.key?('device_timeout')
      mount_point_mode fs['mount_point_mode'] if fs['mount_point_mode']
      filesystem_tools fs['filesystem_tools'] if fs.key?('filesystem_tools')
      size fs['size'] if fs['size']
      stripes fs['stripes'] if fs['stripes']
      mirrors fs['mirrors'] if fs['mirrors']
      mount fs['mount'] if fs['mount']
      options fs['options'] if fs['options']
      user fs['user'] if fs['user']
      group fs['group'] if fs['group']
      mode fs['mode'] if fs['mode']
      pass fs['pass'] if fs['pass']
      dump fs['dump'] if fs['dump']
      force fs['force'] if fs['force']
      ignore_existing fs['ignore_existing'] if fs.key?('ignore_existing')
      action actions
    end
  end
end
