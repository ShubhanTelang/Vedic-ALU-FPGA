# Vedic and conventional ALUs on FPGA

A 16-bit Verilog comparison of timing, estimated power and FPGA resources under the same clock constraint.

## 16-bit post-route comparison

Both designs met a 100 ns clock constraint.

| Metric | Conventional | Vedic |
| --- | ---: | ---: |
| Estimated critical-path delay | 69.51 ns | 50.82 ns |
| Estimated maximum frequency | 14.39 MHz | 19.68 MHz |
| Estimated total on-chip power | 74 mW | 74 mW |
| LUTs | 1,181 | 1,236 |

The estimated delay fell by 26.9% while LUT use increased by 55. These figures describe the tested implementations.

## Publication

First author, [Optimized ALU Implementation using Vedic Mathematics](https://ieeexplore.ieee.org/document/11683082), ICVCS 2026.

## My contribution

I designed a 4-bit prototype and co-developed the 16-bit registered designs. I ran synthesis and place-and-route in Vivado and compared the reports.
