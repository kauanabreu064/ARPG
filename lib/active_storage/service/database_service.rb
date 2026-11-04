# frozen_string_literal: true

require "digest"

module ActiveStorage
  class DatabaseObject < ActiveRecord::Base
    self.table_name = "active_storage_database_objects"
    self.primary_key = "key"
  end

  # Stores the small, normalized character portraits alongside their metadata.
  # Unlike container disk storage, these bytes survive application redeploys.
  class Service::DatabaseService < Service
    def upload(key, io, checksum: nil, **)
      data = io.read.b
      if checksum && Digest::MD5.base64digest(data) != checksum
        raise ActiveStorage::IntegrityError
      end

      instrument :upload, key: key, checksum: checksum do
        DatabaseObject.create!(key: key, data: data)
      end
    end

    def download(key)
      instrument :download, key: key do
        data = DatabaseObject.find_by(key: key)&.data || raise(ActiveStorage::FileNotFoundError)
        block_given? ? yield(data) : data
      end
    end

    def download_chunk(key, range)
      download(key).byteslice(range)
    end

    def delete(key)
      instrument :delete, key: key do
        DatabaseObject.where(key: key).delete_all
      end
    end

    def delete_prefixed(prefix)
      instrument :delete_prefixed, prefix: prefix do
        DatabaseObject.where("key LIKE ?", "#{ActiveRecord::Base.sanitize_sql_like(prefix)}%").delete_all
      end
    end

    def exist?(key)
      instrument :exist, key: key do |payload|
        payload[:exist] = DatabaseObject.exists?(key: key)
      end
    end
  end
end
