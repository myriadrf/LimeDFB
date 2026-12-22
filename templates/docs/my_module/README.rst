.. Copy to docs/docs/<module>/README.rst and replace my_module everywhere.
.. Add the page to the toctree in docs/docs/dfb_list.rst and a row to
.. docs/docs/dfb_list/available_modules.csv.

my_module
=========

Description
-----------
One paragraph: what the module does and where it is used.

**Functionality:**
   - Feature 1
   - Feature 2

Block diagram
-------------

.. Draw with draw.io and save as my_module.drawio.svg next to this file.
.. .. image:: my_module.drawio.svg
..    :align: center
..    :alt: my_module block diagram

Clock domains
-------------
List each clock, its typical frequency and which ports belong to it.
State how clock domain crossings are handled.

Generics
--------

.. list-table::
   :header-rows: 1
   :widths: 25 15 15 45

   * - Name
     - Type
     - Default
     - Description
   * - g_DATA_WIDTH
     - integer
     - 12
     - Width of ``d`` and ``q``

Ports
-----

.. list-table::
   :header-rows: 1
   :widths: 20 10 15 15 40

   * - Name
     - Dir
     - Width
     - Clock
     - Description
   * - clk
     - in
     - 1
     -
     - Clock
   * - reset_n
     - in
     - 1
     - async
     - Active-low reset
   * - d
     - in
     - g_DATA_WIDTH
     - clk
     - Input data
   * - q
     - out
     - g_DATA_WIDTH
     - clk
     - Data delayed by one clock

Timing
------
Latency, throughput and handshake behaviour. Use a wavedrom diagram when the
protocol is not obvious:

.. wavedrom::

   { "signal": [
     { "name": "clk", "wave": "p...." },
     { "name": "d",   "wave": "x345x", "data": ["A", "B", "C"] },
     { "name": "q",   "wave": "xx345", "data": ["A", "B", "C"] }
   ]}

Registers
---------
Only if the module has a register map; otherwise remove this section.

Resource usage
--------------
Optional: LUT / FF / BRAM numbers for a reference device and configuration.

Verification
------------

Testbench: ``my_module/tb/my_module_tb.vhd`` (self-checking).

.. Describe each test run from sim/tests.toml. Cover the items in
.. "Module Structure and Verification", section 2 (function, reset,
.. configuration, random stimulus, back-pressure, corner cases, clock domains,
.. end of test). Explain here any item that does not apply and why.

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Test
     - What it checks
   * - default
     - Reset value, 1000 random words at 12-bit width
   * - width_1
     - Minimum width
   * - width_64_long
     - 64-bit width, 10000 random words

Not applicable: back-pressure (no handshake interface), clock domains (single clock).

Run:

.. code-block:: bash

   my_module/sim/run.sh

Dependencies
------------
Other LimeDFB modules and vendor IP this module needs.
