.. Heading levels on this page: "#" overline = page title, "*" overline =
.. numbered sections, "=" and "-" = levels used inside the included
.. my_module template (section 7). Keep this order so the template nests
.. under section 7.

########################
Documentation Guidelines
########################

************
Introduction
************

The purpose of this document is to establish a set of rules for writing module
documentation, so that every LimeDFB module is described in the same way and
can be used without reading its source code.

Every module has exactly one documentation page. The page is part of the
module: a module without a complete page cannot get the **prod** status
(see :ref:`Module Status <docs/coding_guidelines/module_structure:7. Module status>`).

***********
1. Location
***********

- All documentation lives in ``docs/docs/``, in a folder that mirrors the
  module path:

  .. list-table::
     :header-rows: 1
     :widths: 40 60

     * - Module
       - Documentation page
     * - ``rx_path_top/``
       - ``docs/docs/rx_path_top/README.rst``
     * - ``dsp/decimate_4ch/``
       - ``docs/docs/dsp/decimate_4ch/README.rst``

- Images and diagrams go next to the page that uses them.
- Module folders have no ``doc/`` folder. The module's ``README.md`` gives a
  one-line description and links to the documentation page.
- Every page is listed in the toctree of ``docs/docs/dfb_list.rst`` and has a
  row in ``docs/docs/dfb_list/available_modules.csv``.

*****************
2. Page structure
*****************

Start from the template ``templates/docs/my_module/README.rst``: copy it to
``docs/docs/<module>/README.rst``, replace ``my_module`` everywhere and fill in
every section. Section 7 shows the template's source and the rendered page.

Sections in this order:

.. list-table::
   :header-rows: 1
   :widths: 22 13 65

   * - Section
     - Required
     - Contents
   * - Description
     - yes
     - What the module does, where it is used, list of main features.
   * - Block diagram
     - yes
     - Main sub-blocks and data flow.
   * - Clock domains
     - yes
     - Each clock, its typical frequency, which ports belong to it, how crossings are handled.
   * - Generics
     - yes
     - Name, type, default, allowed range and meaning.
   * - Ports
     - yes
     - Name, direction, width, clock domain and meaning. Standard interfaces
       (AXI-Stream, AXI-Lite) may be grouped into one row per interface.
   * - Timing
     - yes
     - Latency, throughput and handshake behaviour, with a timing diagram when not obvious.
   * - Registers
     - if any
     - Register map: address, name, bits, access, reset value, meaning.
   * - Resource usage
     - no
     - LUT / FF / BRAM / DSP numbers for a reference device and configuration.
   * - Verification
     - yes
     - Testbenches, what each test run checks, and coverage items that do not
       apply and why (see :ref:`What a testbench must verify
       <docs/coding_guidelines/module_structure:2. What a testbench must verify>`).
   * - Dependencies
     - yes
     - Other LimeDFB modules and vendor IP the module needs.

**********
3. Writing
**********

- **Format** - reStructuredText is preferred. Markdown (MyST) is accepted.
- **Language** - English, present tense, active voice.

  Example: "The module packs 12-bit samples into 128-bit words." not
  "Samples will be packed by the module."

- **Names** - signal, generic, file and register names are written as literals
  in text: ``s_axis_tdata``, ``g_DATA_WIDTH``, ``rx_path_top.vhd``. Tables
  are the exception (see below).
- **Numbers** - every number has a unit: clock cycles, ns, MHz, bits, bytes.
- **Audience** - describe what a user of the module needs: interface,
  behaviour, limits and configuration. Implementation details belong in code
  comments.
- **Headings** - page title underlined with ``=``, sections with ``-``,
  subsections with ``^``.
- **Tables** - inside tables, write names as plain text, without
  double-backtick literals. Keep cell text short: table cells do not wrap.

***********
4. Diagrams
***********

- **Block diagrams** - draw.io, saved as ``<name>.drawio.svg``. The file is
  both the image and the editable source; open it in draw.io to change it.
- **Timing diagrams** - ``.. wavedrom::`` directive written directly in the
  page, so the diagram is text and can be reviewed in a diff.
- **Other images** - SVG preferred, PNG accepted. Commit the editable source
  (``.drawio.svg``, ``.odg``) next to the exported image.
- Do not use screenshots of simulator waveforms or tool windows; they cannot be
  edited or reviewed.

*******************
5. Keeping it valid
*******************

- A change to a module's ports, generics, registers, timing or behaviour
  updates its documentation page in the same pull request.
- The *Verification* section lists the test runs from ``sim/tests.toml``.
  Adding or removing a test run updates the table.
- Reviewers check that the page matches the code before merging.

*******************
6. Building locally
*******************

.. code-block:: bash

   cd docs
   python3 -m venv venv && . venv/bin/activate
   pip install -r requirements.txt
   make html            # open _build/html/index.html

The page must build without new warnings.

************************************
7. Example: my_module documentation
************************************

``my_module`` is the template module in ``templates/my_module/``. Its
documentation page is the template for all module pages.

Source of ``templates/docs/my_module/README.rst``:

.. literalinclude:: ../../../templates/docs/my_module/README.rst
   :language: rst

Rendered page:

.. include:: ../../../templates/docs/my_module/README.rst
