require "benchmark"
require "etc"

class PerformanceBenchmark
  attr_reader :warmup_runs,
    :measure_runs,
    :iterations_per_run,
    :sky

  BENCHMARK_METRICS = [
    :passes_on,
    :passes_between,
    :twilights_on,
    :moon_phases,
    :lunar_eclipses,
    :lunar_eclipse_visibility
  ]

  KERNEL = File.expand_path(
    "../spec/support/data/inpop19a_2000_2050_excerpt.bsp",
    __dir__
  )

  PLANETS = %i[mercury venus mars jupiter saturn uranus neptune].freeze

  def initialize(warmup_runs: 2, measure_runs: 3, iterations_per_run: 10)
    @warmup_runs = warmup_runs
    @measure_runs = measure_runs
    @iterations_per_run = iterations_per_run
    @sky = Astronoby::Sky.load(KERNEL)
  end

  def run
    print_env_info
    warmup
    all_results = measure
    print_results(**all_results)
    nil
  end

  private

  def print_env_info
    puts "Astronoby Performance Benchmark"
    puts "  Ruby version : #{RUBY_VERSION}"
    puts "  Date         : #{Date.today}\n\n"
  end

  def warmup
    puts "Warming up (#{warmup_runs} run#{"s" if warmup_runs > 1}, not measured)..."
    warmup_runs.times do
      GC.start
      time_single_run
    end
    puts
  end

  def measure
    puts "Measuring (#{measure_runs} run#{"s" if measure_runs > 1}, each #{iterations_per_run} iterations)..."
    result_arrays = BENCHMARK_METRICS.map { |k| [k, []] }.to_h
    total_times = []

    measure_runs.times do |i|
      GC.start
      start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      single_run_results = time_single_run
      duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start

      BENCHMARK_METRICS.each_with_index do |metric, idx|
        result_arrays[metric] << single_run_results[idx]
      end
      total_times << duration

      puts "  Run #{i + 1}/#{measure_runs} complete."
    end
    puts
    result_arrays.merge(total: total_times)
  end

  def time_single_run
    times = Hash.new(0)
    iterations_per_run.times do
      eclipses = nil

      times[:lunar_eclipses] += time_block do
        eclipses = sky.moon.eclipses
          .between(Time.utc(2025, 1, 1), Time.utc(2026, 1, 1))
      end

      times[:lunar_eclipse_visibility] += time_block do
        eclipse_observers.each do |observer|
          eclipses.each do |eclipse|
            visibility = eclipse.visibility_from(observer)
            visibility.circumstance
            visibility.coverage(:total)
          end
        end
      end

      times[:moon_phases] += time_block do
        sky.moon.phases.between(Time.utc(2025, 1, 1), Time.utc(2026, 1, 1))
      end

      PLANETS.zip(planet_observers).each do |planet, observer|
        local_sky = sky.over(observer)
        target = sky.public_send(planet)

        times[:passes_on] += time_block do
          (Date.new(2025, 5, 1)..Date.new(2025, 6, 1)).each do |date|
            local_sky.passes(target).on(date)
          end
        end
        times[:passes_between] += time_block do
          local_sky
            .passes(target)
            .between(Time.utc(2025, 7, 1), Time.utc(2025, 8, 1))
        end
        times[:twilights_on] += time_block do
          (Date.new(2025, 5, 1)..Date.new(2025, 6, 1)).each do |date|
            local_sky.twilights.on(date)
          end
        end
      end
    end

    BENCHMARK_METRICS.map { |k| times[k] }
  end

  def planet_observers
    @planet_observers ||= PLANETS.each_index.map do |index|
      Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(-36 + index * 12),
        longitude: Astronoby::Angle.from_degrees(36 - index * 12)
      )
    end
  end

  def eclipse_observers
    @eclipse_observers ||= (-8..8).map do |step|
      Astronoby::Observer.new(
        latitude: Astronoby::Angle.from_degrees(step * 10),
        longitude: Astronoby::Angle.from_degrees(step * 22)
      )
    end
  end

  def time_block
    start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    yield
    Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
  end

  def print_results(**results)
    puts "RESULTS (fastest and mean of #{measure_runs} run#{"s" if measure_runs > 1}, each #{iterations_per_run} iterations):"
    max_label_length = results.keys.map { |label| label.to_s.length + 1 }.max
    results.each do |label, data|
      puts formatted_result(label, data, max_label_length)
    end
  end

  def formatted_result(label, data, label_width)
    format(
      "  %-#{label_width}s  min %6.2f  mean %6.2f ± %5.2f sec",
      "#{label}:",
      data.min,
      mean(data),
      stddev(data)
    )
  end

  def mean(array)
    array.sum(0.0) / array.size
  end

  def stddev(array)
    m = mean(array)
    Math.sqrt(array.sum { |x| (x - m)**2 } / array.size)
  end
end
