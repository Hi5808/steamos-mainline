# Patch index

Base: Mesa `5a07217f` + PanVK-kbase fork `5b87b74d` series = local commit `49d500b` ("kbase series applied"), branch `kbase-applied` in `mesa-full`.
Apply with `git am patches/mesa/00*.patch` (or the single `patches/mesa/ALL-20-series.mbox`). Times are commit times, HST 2026-10-16/17.
"Proof" names the measurement that shows the patch works; see RESEARCH.md §6 for detail and source logs.

| # | Commit | Time | Title | Purpose | Proof (board, test) |
|---|---|---|---|---|---|
| 0001 | `de2237b` | 23:31 | panvk: fix depth-bounds FS robustness state (DEVICE_DEFAULT hit UNREACHABLE) | handle the DEVICE_DEFAULT robustness state in the depth-bounds FS | rock5bp depth-bounds 115P/35NS; pre-fix failure not separately logged |
| 0002 | `19cfc8b` | 23:45 | panvk: gpu_prerast VS-output lowering adds CF, don't preserve CF metadata | fix NIR validation abort on the first test of 7 dEQP groups | rock5bp: rc=134 aborts → groups run (19cfc8b assert table) |
| 0003 | `256c5fd` | 23:52 | panvk: only run pan_nir_lower_mediump_io on VS/FS | stop the mediump-IO assert on GS/TCS | rock5bp geometry 196 Crash → 194P/2Crash (assert), 196P/4NS (ndebug) |
| 0004 | `8a4d08d` | 00:22 | panvk: drop dead arrayed I/O vars when turning GS/TCS into compute kernels | remove dead arrayed vars that broke GS/TCS→compute | rock5bp clipping assert → 126P/54F/128Crash |
| 0005 | `d93bf5d` | 00:26 | panvk: DCE before dropping dead TES inputs so compact arrayed vars don't survive the TES->VS switch | same for TES | clipping assert 176P/68F/64Crash |
| 0006 | `055b5ae` | 00:37 | panvk: pack GS clip/cull outputs and remap GS/TCS clip/cull inputs to the packed record layout | correct clip/cull distances through GS/TCS | clipping assert 202P/14F/92Crash, ndebug 252P/16F/40Crash |
| 0007 | `1c72ff4` | 00:38 | panvk/csf: mark BASE_INSTANCE dirty for the indirect TES draw in gpu_prerast_tess | fix BASE_INSTANCE assert in emulated tess | tessellation assert 106P/85Crash → 191P/59NS (with 0008, at f8efd00) |
| 0008 | `cc29184` | 00:38 | panvk: keep PSIZ/LAYER/VIEWPORT/PRIMITIVE_ID scalar in the gpu_prerast passthrough VS | fix point-size vec4 assert | (with 0007) |
| 0009 | `f8efd00` | 00:43 | panvk: give the FS the raw cull distances; build remapped GS/TCS clip/cull loads with the builder | FS reads real gl_CullDistance; fix stale use-lists | rock5bp clipping **308/308** assert+ndebug |
| 0010 | `778956f` | 00:52 | panvk: drop xfb_info when turning the GS into a compute kernel | fix nir_validate abort in XFB+GS | xfb-simple assert 20P/234Crash → 254P/146NS |
| 0011 | `f144ee7` | 00:53 | panvk: make gl_ViewportIndex readable in the fragment shader | FS sees ViewportIndex with emulated viewports | multiviewport 152P/60F → **212/212** |
| 0012 | `af71cfc` | 00:55 | panvk/csf: round vertex buffer sizes down to whole strides | spec-correct robustBufferAccess2 vertex OOB | spec fix; robustness2 2 fails unchanged |
| 0013 | `d5e258e` | 00:59 | panvk/csf: gpu_prerast barriers: COMPUTE as producer, keep tiler self-wait when waited on | sync VS-with-stores compute kernels; fix `emit_barrier_csf` assert | robustness2 assert 2 Crash → 2 Fail; no asserts in any group at d5e258e |
| 0014 | `b2e12f7` | 01:41 | wsi/x11: report present timing completions on the sw (XPutImage/MIT-SHM) path | D3D12 swapchain presents with VK_EXT_present_timing | RK1 vkd3d triangle with present_timing on: 687.0 fps, renders (not verified on rock5bp) |
| 0015 | `95a35d6` | 02:49 | panvk/csf: accept VK_PIPELINE_STAGE_2_NONE in CmdWriteTimestamp2 | map NONE → TOP_OF_PIPE | rock5bp: all 7 timestamp-assert crashes run (e.g. query_timestamp 20/0, suspend_resume_opts 547/0 ×3) |
| 0016 | `1304ba2` | 02:53 | panvk/csf: clamp the fragment bbox of attachment-less passes to the drawn area | hypothesis fix for attachment-less hangs | **Did not fix** (6 tests still hang); superseded by 0018; keep/drop undecided |
| 0017 | `512908d` | 09:02 | kbase: only route generic BOs through the dma-heap when imports stay CPU/GPU coherent | fix CPU/GPU incoherence of dma-heap BOs on RK3588 kbase | RK1 api.smoke 2/8 → 8/8 with default env |
| 0018 | `421748d` | 09:39 | panvk/csf: limit the tiler bin-pointer budget of layered tiler contexts | fix GPU hang of large layered passes | rock5bp+RK1: draw_uav_only 21/0, null_rtv 20/0, atomic 159/0, 160/0, rendering_no_attachments_layers 1040/0, unused_attachments 5227/0; noatt repro all pass |
| 0019 | `964e4f2` | 09:51 | panvk: route out-of-bounds software index fetches to the OOB sink | fix VA 0x1000 fault in stream-output emulation | rock5bp index_buffer_edge_case_stream_output 49/0, 0 job timeouts (not yet on RK1) |
| 0020 | `f592c35` | 10:49 | kbase: back dma-buf BOs with write-combined DRM dumb buffers when the dma-heap is incoherent | placed maps for 32-bit WoW64 on kbase | RK1 smoke 8/8; DXVK x32 Heaven renders (no MEMORY_MAP_FAILED) |

## VKD3D-Proton
| # | Against | Title | Purpose | Proof |
|---|---|---|---|---|
| vkd3d-0001 | VKD3D-Proton 3.0.1 `libs/vkd3d/memory.c` | readback: no-HOST_CACHED fallback | use HV\|COHERENT for READBACK when no HOST_CACHED type exists (panthor uAPI < 1.7) | rock5bp test_clear_render_target_view 735/0, test_draw_instanced 20/0 (were E_OUTOFMEMORY + hang) |

Duplicate early copies of 0001–0004 (named `0001-*`) exist in `fixes/` on the box; they are identical in content to the series and are not repeated here.
