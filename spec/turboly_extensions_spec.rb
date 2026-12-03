require 'helper'
require 'delayed/command'

# Specs for features that only exist in the Turboly fork of delayed_job.
describe 'Turboly fork extensions' do
  describe 'exclude specified queues' do
    it 'defaults to false' do
      expect(Delayed::Worker.exclude_specified_queues).to eq(false)
    end

    it 'is set from worker options' do
      Delayed::Worker.new(:queues => %w[mailers], :exclude_specified_queues => true)
      expect(Delayed::Worker.exclude_specified_queues).to eq(true)
    end

    it 'is reset by Delayed::Worker.reset' do
      Delayed::Worker.exclude_specified_queues = true
      Delayed::Worker.reset
      expect(Delayed::Worker.exclude_specified_queues).to eq(false)
    end

    it 'is parsed from the --exclude-specified-queues command option' do
      command = Delayed::Command.new(['--queues=mailers,tasks', '--exclude-specified-queues'])
      options = command.instance_variable_get(:@options)
      expect(options[:queues]).to eq(%w[mailers tasks])
      expect(options[:exclude_specified_queues]).to eq(true)
    end

    it 'is not set when the command option is absent' do
      command = Delayed::Command.new(['--queues=mailers'])
      expect(command.instance_variable_get(:@options)).not_to have_key(:exclude_specified_queues)
    end

    context 'when working off jobs' do
      before do
        Delayed::Job.delete_all
        Delayed::Job.enqueue SimpleJob.new, :queue => 'mailers'
        Delayed::Job.enqueue SimpleJob.new, :queue => 'tasks'
        Delayed::Job.enqueue SimpleJob.new, :queue => 'reports'
        SimpleJob.runs = 0
      end

      it 'only runs the specified queues by default' do
        Delayed::Worker.new(:queues => %w[mailers]).work_off
        expect(Delayed::Job.all.map(&:queue)).to match_array(%w[tasks reports])
      end

      it 'skips the specified queues when exclusion is enabled' do
        Delayed::Worker.new(:queues => %w[mailers], :exclude_specified_queues => true).work_off
        expect(Delayed::Job.all.map(&:queue)).to eq(['mailers'])
      end
    end
  end

  describe 'notes' do
    it 'defaults notes to an empty string' do
      job = Delayed::Job.enqueue SimpleJob.new
      expect(job.notes).to eq('')
    end

    it 'keeps notes passed on enqueue' do
      job = Delayed::Job.enqueue SimpleJob.new, :notes => 'import #42'
      expect(job.notes).to eq('import #42')
    end

    it 'keeps notes passed through #delay' do
      job = 'hello'.delay(:notes => 'via delay').length
      expect(job.notes).to eq('via delay')
    end
  end
end
