Available modules
=================

Here you can find summary of available modules and their status.

**Status description:**
    * **dev**  - module is under development or does not meet all **prod** requirements yet
    * **prod** - module follows the standard layout, has self-checking testbenches that pass in CI,
      complete documentation, and is used in released LimeSDR gateware

The full criteria are in
:ref:`Module Status <docs/coding_guidelines/module_structure:7. Module status>`.

.. csv-table:: Table 1. Available modules
    :file: ./dfb_list/available_modules.csv
    :header-rows: 1
    :align: left

.. toctree::
   :maxdepth: 3
   :hidden:

   ./lms7002_top/README.md
   ./rx_path_top/README.md
   ./tx_path_top/README.md
   ./lime_txpct_fifo/README.md
   ./afe79xx/README.md

