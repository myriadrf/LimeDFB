:orphan:

Self-checking VHDL testbench template
=====================================

Template for a self-checking testbench. It uses ``limedfb_tb_pkg`` for checks
and ends with ``tb_finish``, which the test runner requires to mark the test as
passed. Rules and coverage requirements are in
:ref:`Module Structure and Verification <docs/coding_guidelines/module_structure:Module Structure and Verification>`.

Source: ``templates/my_module/tb/my_module_tb.vhd``

.. literalinclude:: ../../../templates/my_module/tb/my_module_tb.vhd
   :language: vhdl

The matching simulation manifest, ``templates/my_module/sim/tests.toml``:

.. literalinclude:: ../../../templates/my_module/sim/tests.toml
   :language: toml
