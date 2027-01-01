# Repurposed • asset production record

The current service checks, CC0 animation register, and reproduction steps are in [Phase 2](PHASE-2.md). The sections below describe the initial asset pass.

## Access and provenance

This build uses offline files at runtime. No uploads, purchases, paid API tasks or new account sessions were made. The cloud proxy refused the direct vendor sites and API probes with CONNECT 403. This is a network policy result. It does not establish vendor availability in any region. The restricted domain proposal in environment settings is pending review. OAuth sign-in, API keys and permission to spend credits remain separate from network access.

| Tool | Evidence and next authorized route |
|---|---|
| Blender | Installed 4.3.2. Ran background Python import, cleaning, decimation, UV projection, material creation, skinning, animation, packing and GLB export. No Draco extension needed. |
| Meshy | Read the [official MCP guide](https://github.com/meshy-dev/meshy-mcp-server) via GitHub. Text preview then refinement, single/multiple reference images, texturing and rigging are supported. Requires hosted OAuth or a Meshy API key. No authorized connection available. |
| Tripo | Read the [official Studio MCP guide](https://github.com/Tripo-Developer/Tripo-Studio-MCP) via GitHub. Its hosted endpoint uses OAuth 2.1. PBR text/image tasks and Blender rig exports are documented. No session or API binding available. |
| Fal | Inspected [official client endpoint definitions](https://github.com/fal-ai/fal-js/blob/main/libs/client/src/types/endpoints.ts) on GitHub. Candidates include fal-ai/trellis-2, fal-ai/hunyuan-3d/v3.1/rapid/image-to-3d and fal-ai/meshy/v6/text-to-3d. No Fal key available. Prices, entitlement and current uptime unverified. |
| Mixamo | Website blocked. No Adobe session or authorized FBX available. No animations obtained from Mixamo or retargeted from its skeleton. The researcher uses Quaternius motion on the matching native rig. |
| Poly Haven | Direct site, API and CDN blocked. Used CC0 redistributions on GitHub, including 1K concrete, steel, pine, jersey and ground maps and an Empty Warehouse panorama. The mirrors are independent of Poly Haven. |

### Incoming generation test

Fetched [octo.ply](https://github.com/mrbid/AIGeneratedGame/blob/e4f686dbbe402af5614ad01b6971e94aef2607fa/assets/ply/octo.ply) for inspection only. Its [publisher attributes the project's 3D models](https://github.com/mrbid/AIGeneratedGame/blob/e4f686dbbe402af5614ad01b6971e94aef2607fa/README.MD) to Meshy community members. This is a pre-existing, third-party export. Independent task provenance and individual licensing could not be confirmed. See reports/incoming.json. Blender found 17,561 vertices, 35,122 triangles, no nonmanifold edges, one color attribute, no UVs, images, materials, bones or clips. Reject for shipping. It exceeds the organism budget and is excluded from distributions.

Use licensed, self-contained GLBs for replacements. Keep any new download outside game/ until cleared. Record creator, task ID, permitted use, date, URL and SHA-256. Verify usage terms for both the source image and output. For a humanoid FBX use Blender's FBX importer, match the rest pose and local bone axes, bake the mapped motion on a copy, check foot contact, then export the action as an NLA track. This FBX route has not been tested here.

## Reproduction

Run from Repurposed/ with Python 3, Pillow, Blender 4.3, Node 24, npm and Godot 4.7.2. Godot needs no Python, npm, Blender or network to run the supplied project. Rebuilding replaces generated assets, so keep manual edits in separate files. Use an empty cache outside the project. Blender must be given an absolute script path.

```sh
set -eu
cache="$(mktemp -d)"
python3 production/fetch.py "$cache/source"
blender -b --factory-startup -t 4 --python-exit-code 1 -P "$PWD/production/audit.py" -- "$cache/intake.json" "$cache/source/originals/doc.glb" "$cache/source/originals/van.glb"
blender -b --factory-startup -t 4 --python-exit-code 1 -P "$PWD/production/process.py" -- "$cache/source" props researcher transport organism growth
python3 production/manifest.py
npm install --prefix "$cache" --no-audit --no-fund --ignore-scripts gltf-validator@2.0.0-dev.3.10
NODE_PATH="$cache/node_modules" node production/validate.cjs
godot --headless --editor --path game --import
godot --headless --path game -s tests/assets.gd
godot --path game --audio-driver Dummy --resolution 832x520 -s tests/studio.gd
```

The studio pass needs OpenGL and a display. To inspect a candidate in isolation substitute its path for the GLBs in the audit command. Inspect the JSON, verify the licence separately, then review a full rotation and each motion in Blender. Automated checks cannot establish artistic quality or grant a licence.

## Register

- asset-manifest.json records measured GLB triangle counts, budgets, embedded texture dimensions, material names, skeleton joints, clips and file hashes. production/sources.json links each input to its original source and revision-pinned download with SHA-256. Godot extracts embedded maps into models/ on import.
- [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) inputs include [Quaternius](https://github.com/Yametech12/ghostname-3d-assets/blob/3ba341c4346e7833da316f4f8b127d349ca89041/README.md), [Kenney](https://github.com/Arslan12216775/kenney_car-kit/blob/153591d606970058a4d0e44aeadf435c2d3f89ed/License.txt), [Poly Haven](https://polyhaven.com/license) via [Zuujis](https://github.com/zuujis-cc0) and [Empty Warehouse 01](https://polyhaven.com/a/empty_warehouse_01) via pmndrs/drei-assets. Source paths for the Quaternius and Kenney inputs use shortened local names.
- The hazard suit reuses clothing, skin weights, skeleton and seven selected clips. Blender adds the hood, respirator, harness, boots, pads and woven PBR finish. The van retains its authored shell and wheels with new glazing, cockpit, trim, grille, light rack and surface treatment. These are stylized adaptations. The original Suture organism has a custom mantle mesh, jointed limbs, sensory tendrils, three motions and baked vascular maps.
- The wall colony is an 8,672-triangle environment feature. Heavy machinery and the large storage cart have separate 4,000 and 3,000 triangle limits. Small props are capped at 1,500. The van's wheel palette remains 512² and the jersey maps use the source aspect ratio. PBR channels are applied by surface. Solid trim, lights and glass use material constants. Chemistry glass and fine instrument parts require close-range review before final art approval.
- Reports include Khronos validation, Godot checks and actual engine renders. Warnings describe tangent generation on import and skinned mesh hierarchy. The engine test checks material bindings and bone changes, not anatomical realism, skin penetration or animation foot sliding.

## Other content and tooling

- The live game uses original facility layout, game scripts, sound effects, adaptive tonal layers, and animation of the wall growth. production/sound.py builds WAVs with NumPy and FFmpeg's Flite SLT synthesizer. The evacuation message is synthetic speech. No licensed music recordings or external music files are used.
- Barlow Condensed SemiBold by the Barlow Project Authors is bundled under SIL Open Font License 1.1. See game/fonts/OFL.txt. Source is the [Google Fonts distribution](https://github.com/google/fonts/tree/main/ofl/barlowcondensed).
- Godot is MIT licensed. Engine notices and component credits are in GODOT-LICENSE.txt and GODOT-COPYRIGHT.txt. Third-party licences cover the named inputs only.
- The free Blender build here did not include the optional Draco library. These files are ordinary uncompressed GLBs. Godot builds its own mesh LODs and S3TC mipmaps. When adding a new PBR map, select VRAM Compressed in Import, turn on mipmaps and reimport. Keep the generated import sidecars.
- Run the Blender command above with production/check_blends.py in place of production/process.py and no trailing arguments to verify packed image dependencies. Generated .blend files are editable stages. Baking new edits requires re-exporting the selection, reimporting and updating the manifest.
