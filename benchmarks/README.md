# Performance benchmark

`performance.rb` times the event searches of `Astronoby::Sky` and `Astronoby::LocalSky` on the INPOP19a excerpt used by the specs: the passes of the planets, twilights, Moon phases, lunar eclipses and their visibility. Each planet has its own fixed observer, so every run does the same work. Run it in the console before and after a change:

    $ bin/console

```rb
require_relative "benchmarks/performance"

PerformanceBenchmark.new.run
```

For fast feedback, you can customise the parameters:

```rb
PerformanceBenchmark
  .new(warmup_runs: 1, measure_runs: 3, iterations_per_run: 5)
  .run
```

Each line gives the fastest of the measured runs, then their mean and standard deviation. Timings depend on the machine and on what else runs on it, so compare the fastest runs of two benchmarks made one after the other on the same machine.

The accuracy of the library is measured against IMCCE in `accuracy/`, see [Accuracy](../docs/accuracy.md).
