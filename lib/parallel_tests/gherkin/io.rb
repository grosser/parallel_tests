# frozen_string_literal: true
require 'parallel_tests'

module ParallelTests
  module Gherkin
    module Io
      def prepare_io(path_or_io)
        if path_or_io.respond_to?(:write)
          path_or_io
        else # its a path
          file = File.open(path_or_io, 'a')

          at_exit do
            unless file.closed?
              file.flush
              file.close
            end
          end

          reset_log(file)
          file
        end
      end

      # Workers can start in any order, even after another batch has finished.
      # Only the first opener of each output path should clear the previous run.
      def reset_log(file)
        return file.truncate(0) unless ENV['PARALLEL_PID_FILE']

        File.open("#{ParallelTests.pid_file_path}.logs", 'a+') do |paths|
          paths.flock File::LOCK_EX
          paths.rewind
          path = File.realpath(file.path).dump
          next if paths.each_line(chomp: true).include?(path)

          file.truncate(0)
          paths.puts path
        end
      end

      # do not let multiple processes get in each others way
      def lock_output(io = @io)
        if io.is_a?(File)
          begin
            io.flock File::LOCK_EX
            yield
            io.flush
          ensure
            io.flock File::LOCK_UN
          end
        else
          yield
        end
      end
    end
  end
end
