# frozen_string_literal: true
require 'cucumber/formatter/rerun'
require 'parallel_tests/gherkin/io'
require 'stringio'

module ParallelTests
  module Cucumber
    class FailuresLogger < ::Cucumber::Formatter::Rerun
      include ParallelTests::Gherkin::Io

      def initialize(config)
        output = prepare_io(config.out_stream)
        # Rerun finalizes the last failed scenario in its test_run_finished
        # handler. Let it do so without reopening or writing to the shared log.
        super(config.with_options(out_stream: StringIO.new))

        config.on_event :test_run_finished do
          next if @failures.empty?

          lock_output(output) do
            @failures.each do |file, lines|
              lines.each do |line|
                output.print "#{file}:#{line} "
              end
            end
          end
        end
      end
    end
  end
end
