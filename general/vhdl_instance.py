#
# This file is part of LimeDFB.
#
# Copyright (c) 2024-2026 Lime Microsystems.
#
# SPDX-License-Identifier: Apache-2.0

from migen import *

from litex.build.vhd2v_converter import VHD2VConverter

# VHDL Instance ------------------------------------------------------------------------------------

class VHDLInstance(VHD2VConverter):
    """
    Instance of a VHDL entity, with its sources.

    Used as an ``Instance``, but also adds the VHDL sources to the platform, or converts them to
    Verilog when the toolchain does not support VHDL. Must be added as a submodule: assign it to an
    attribute of a ``LiteXModule`` (or add it to ``self.submodules``), not to ``self.specials``.

    Parameters
    ----------
    platform : GenericPlatform
        Platform the sources are added to.
    entity : str
        Name of the VHDL entity.
    files : list of str
        VHDL sources of the entity and of its dependencies.
    flatten_source : bool
        Flatten the converted Verilog with Yosys (only used when converting).
    force_convert : bool, optional
        Convert to Verilog even when the toolchain supports VHDL. Defaults to ``platform.vhd2v_force``.
    **kwargs
        Generics (``p_``) and ports (``i_``/``o_``/``io_``), as for ``Instance``.
    """
    def __init__(self, platform, entity, files, flatten_source=True, force_convert=None, **kwargs):
        if force_convert is None:
            force_convert = platform.vhd2v_force
        # An Instance is passed rather than params: with params, VHD2VConverter does not set the
        # generics when the toolchain supports VHDL.
        super().__init__(platform,
            instance       = Instance(entity, **kwargs),
            files          = list(files),
            work_package   = "work",
            flatten_source = flatten_source,
            force_convert  = force_convert,
            add_instance   = True,
        )
