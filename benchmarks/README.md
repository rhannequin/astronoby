# Performance benchmark

`performance.rb` times rise, transit and set, twilights, Moon phases and lunar eclipses on the INPOP19a excerpt used by the specs. Run it in the console before and after a change:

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

Timings depend on the machine and on what else runs on it, so compare runs made one after the other on the same machine, and keep the fastest of several.

The accuracy of the library is measured against IMCCE in `accuracy/`, see [Accuracy](../docs/accuracy.md).
