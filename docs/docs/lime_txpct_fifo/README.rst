lime_txpct_fifo
===============

Description
-----------
Packet FIFO for the TX path. It stores stream packets (one 128-bit header word
followed by 128-bit payload words) in a payload RAM and a packet metadata RAM,
shows the oldest packet's header to external logic, and outputs the payload
when told to. ``tx_path_top`` uses it to start each TX packet at its sample
number (timestamp) and to drop packets that arrive too late. Used by every
LimeSDR_GW target.

**Functionality:**
   - Stores a packet only when its whole payload fits in the payload RAM.
   - Timestamped packets (``sync_dis`` = 0): ``pct_valid`` and ``pct_header``
     show the oldest packet; ``pct_rd`` outputs it, ``pct_clr`` discards it.
   - Packets with ``sync_dis`` = 1 are output automatically, optionally after
     a start-up buffering threshold.
   - Any payload RAM depth, including non-power-of-two sizes.

Clock domains
-------------
One clock, ``clk``. ``rst`` is synchronous and active high.

Generics
--------

.. list-table::
   :header-rows: 1
   :widths: 25 15 15 45

   * - Name
     - Type
     - Default
     - Description
   * - g_MAX_FIFO_WORDS
     - positive
     - 1024
     - Payload RAM depth in 128-bit words (TX_MAX_PCT_SIZE / 16 in
       LimeSDR_GW: 1024 or 512)
   * - g_MAX_PACKETS
     - positive
     - 4
     - Metadata RAM depth in packets (16 in LimeSDR_GW)

Ports
-----

.. list-table::
   :header-rows: 1
   :widths: 22 8 12 58

   * - Name
     - Dir
     - Width
     - Description
   * - clk
     - in
     - 1
     - Clock
   * - rst
     - in
     - 1
     - Synchronous reset, active high. Clears all stored packets and re-arms
       the start-up buffering
   * - s_axis_tdata, s_axis_tvalid, s_axis_tready
     - in/out
     - 128
     - Packet input: header word, then payload words. No TLAST: the length
       comes from the header
   * - m_axis_tdata, m_axis_tvalid, m_axis_tready
     - out/in
     - 128
     - Payload output (header removed). No TLAST
   * - pct_valid
     - out
     - 1
     - The oldest packet is a timestamped packet waiting for pct_rd or pct_clr
   * - pct_header
     - out
     - 128
     - Header of the oldest packet: sample number in bits 127:64, payload
       bytes in 23:8, sync_dis in bit 4, other bits 0
   * - pct_rd
     - in
     - 1
     - One-clock pulse while pct_valid = 1: output the packet
   * - pct_clr
     - in
     - 1
     - One-clock pulse while pct_valid = 1: discard the packet (wins over pct_rd)
   * - pct_buff_cnt
     - in
     - 8
     - Extra packets to buffer before the first sync_dis packet starts
       (capped to g_MAX_PACKETS - 1)
   * - payload_buff_cnt
     - in
     - 16
     - Payload words to buffer before the first sync_dis packet starts
       (0 = off, capped to g_MAX_FIFO_WORDS)
   * - debug_*
     - out
     -
     - Internal counters and state machine states, for logic analyzers

Packet format
-------------

.. list-table::
   :header-rows: 1
   :widths: 25 75

   * - Header bits
     - Meaning
   * - 127:64
     - Sample number (timestamp)
   * - 23:8
     - Payload length in bytes. Only bits 23:12 are used: the length is
       rounded down to whole 128-bit words
   * - 4
     - sync_dis: 1 = output without waiting for pct_rd
   * - other
     - Ignored

Operation
---------

Write side: after the header, ``s_axis_tready`` stays low until the whole
payload fits in the free payload RAM, then the payload is accepted. A payload
longer than ``g_MAX_FIFO_WORDS`` never fits and stops the input. Besides the
oldest packet (loaded for reading), up to ``g_MAX_PACKETS`` packets wait in the
metadata RAM.

Read side: the oldest packet is loaded from the metadata RAM. For a
timestamped packet ``pct_valid`` goes high and the FIFO waits for ``pct_rd``
or ``pct_clr``. A sync_dis packet starts by itself.

Start-up buffering applies to sync_dis packets only. The first one starts when
at least ``pct_buff_cnt`` more packets are stored behind it and (if
``payload_buff_cnt`` is not 0) at least ``payload_buff_cnt`` payload words are
stored, or when the write side cannot store more. After that, sync_dis packets
start without waiting until the next ``rst``.

Verification
------------

Testbenches in ``lime_txpct_fifo/tb/``, both self-checking:

- ``lime_txpct_fifo_tb.vhd``: directed cases with fixed packets and expected
  signal values.
- ``lime_txpct_fifo_random_tb.vhd``: long random runs against a scoreboard,
  with the packet read control of ``tx_path_top.py``. A sample counter counts
  every clock; while ``pct_valid`` = 1, ``pct_rd`` is pulsed when the counter
  equals the packet's sample number and ``pct_clr`` when it is past it. Every
  output word, every ``pct_header`` and every read and discard decision is
  checked.

lime_txpct_fifo (directed)
^^^^^^^^^^^^^^^^^^^^^^^^^^

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Test
     - What it checks
   * - cases_16w_4p
     - 16-word / 4-packet buffer, CASE 1-25: short and long packets,
       metadata full, payload that does not fit, output back-pressure,
       pct_clr, RAM wrap-around, pct_buff_cnt and payload_buff_cnt
       thresholds and their caps, zero-length payload, reset in the middle of
       a stream, thresholds released when the write side stalls
   * - large_1024w_16p, large_3072w_16p, large_4096w_16p
     - CASE L1-L4 with large buffers: 4 KB packets (255 payload words), all
       payload address bits, wrap-around, payload_buff_cnt 0xFFFF and 0x0201,
       exact fill. 3072 words is a non-power-of-two depth

lime_txpct_fifo_random
^^^^^^^^^^^^^^^^^^^^^^

Packets of random length with random input gaps and random
``m_axis_tready``; header bits the FIFO does not use hold random values.

.. list-table::
   :header-rows: 1
   :widths: 30 70

   * - Test
     - What it checks
   * - timestamped_512w, timestamped_1024w
     - 300 timestamped packets of 1-255 words with the LimeSDR_GW buffer
       sizes; packets read on time and discarded when late
   * - sync_dis_512w
     - 300 sync_dis packets, output ready 50 %
   * - mixed_1024w
     - Timestamped and sync_dis packets mixed
   * - small_packets
     - 2000 packets of 0-8 words: metadata RAM full, zero-length packets
   * - sync_dis_thresholds
     - pct_buff_cnt = 3, payload_buff_cnt = 600 (capped): all data
       delivered, no deadlock
   * - non_pow2_3072w
     - 3072-word payload RAM: address wrap at a non-power-of-two depth
   * - non_pow2_exact_fill
     - 3072-word RAM filled exactly (16 packets of 192 words) while the
       oldest packet waits for its sample number, repeated after wrap-around
   * - slow_output
     - Output ready 20 %, input always valid: the FIFO is full most of the
       time

Not applicable: clock domains (single clock).

Limitations
^^^^^^^^^^^

- ``CASE L2`` of the directed testbench needs ``g_MAX_FIFO_WORDS`` of at
  least 765, so 512 words is covered by the random runs only.
- The payload length must be a multiple of 16 bytes; lower bits are ignored.

Run:

.. code-block:: bash

   lime_txpct_fifo/sim/run.sh                                  # all tests
   lime_txpct_fifo/sim/run.sh -t 'lime_txpct_fifo_random/*'    # random runs only

Dependencies
------------
``simple_dual_port_ram`` (``simple_dual_port_ram/src/simple_dual_port_ram.vhd``),
listed in ``DEP_FILES``.
