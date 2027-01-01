# Repurposed Phase 2

Facility A-17, its crew, and both escape routes carry forward from v0.1. The Suture is the organism. Its contamination spreads visibly across exposed hosts and leaves residue in the lab and loading bay. Conversion grants mass and eventually unlocks the existing exit. The earlier build remains separately available.

## Infection and animation

| Stage | Presentation |
| --- | --- |
| Uninfected | Existing idle, walk and run on the field suit rig |
| Onset | A retargeted chest reaction, a short lunge and the first dark vessels |
| Progression | Retargeted stagger, uneven shoulders and a guarding arm |
| Distress | A descending stance, tremor and widening surface infection |
| Conversion | A retargeted fall with authored contortion and a staged material transition |
| Repurposed | An independently rigged shell unfolds, settles and leaves tissue behind |

Hold the interaction key until infection takes hold. Releasing early or losing the target cancels contact. Once established, the sequence takes about 2.8 seconds and can finish while the player moves. Mass and the air refill are applied at completion. Saves retain completed captures. Loading a save made mid-conversion restores the host before conversion. Existing saves remain compatible.

The Blender pass tapered the field suit's glove silhouette, widened the organism's mantle and refined its lower leg contours. The runtime material adds branching vessels, a moving spread boundary and a wet roughness response over the existing fabric. The facility uses its shared colony mesh for additional floor and wall growth, keeping the existing collision and navigation. Five new original mono sound effects play from the host position. Existing ambience, speech, music, and gameplay effects remain in place.

## External asset access

Checks were limited to one pass through the supplied vendor pages. The cloud proxy returned CONNECT 403 for Meshy's quick start, Tripo's developer portal, the Fal model pages and the Quaternius pack site. This is a network restriction before vendor authentication. No Meshy, Tripo or Fal API key was exposed to the shell. No paid calls, account changes, subscriptions or downloads requiring vendor credentials were attempted.

| Source | What was verified |
| --- | --- |
| Meshy | The official GitHub integration guide documents bearer key or OAuth access, text-to-3D preview and refinement, image-to-3D, texture, remesh, and rigging. The developer quick start and live API could not be exercised from this cloud session. |
| Tripo | The official Python SDK documents `TRIPO_API_KEY`, text/image generation, waiting for a task and downloading its output, and a balance query. The developer portal was blocked. |
| Fal | The official client schema lists `fal-ai/trellis-2` and Hunyuan3D v3.1 rapid and pro endpoints. It listed Tripo H3.1, but did not confirm an H3.5 endpoint. The live model pages, H3.5 availability and pricing remain unverified. Fal queue calls require an authorized key. |
| Microsoft TRELLIS.2 | No NVIDIA device, management tool or render device was exposed. Installation or inference was skipped after the hardware check. |
| Quaternius and KinemIQ | The publisher's KinemIQ v1.0 GitHub release supplied CC0 Quaternius Universal Animation Library motion. The GLB ZIP was checked against its published SHA-256 before extracting the three clips. |
| Stuff.zip | The outer archive contains FBX animation files and a nested zombie pack. No standalone license text was present in either listing. The user described the pack as copyright-free. The inspected Injured Walk file embeds Mixamo names. The public build uses the requested CC0 substitutes, and packages no file from the supplied archive. |

Sources: [Meshy developer quick start](https://docs.meshy.ai/en/api/quick-start), [Meshy integration guide](https://github.com/meshy-dev/meshy-mcp-server), [Tripo developer portal](https://developers.tripo3d.ai/en), [Tripo Python SDK](https://github.com/Tripo-Developer/tripo-python-sdk), [Fal schema](https://github.com/fal-ai/fal-js/blob/main/libs/client/src/types/endpoints.ts), [TRELLIS.2](https://github.com/microsoft/TRELLIS.2), [KinemIQ v1.0](https://github.com/Kinemiq/free-game-animations/releases/tag/v1.0), and [Quaternius UAL](https://quaternius.com/packs/universalanimationlibrary.html).

## Rebuild and verify

Run the baseline commands in PIPELINE.md for the original assets. Then run the animation and sound pass from this folder. The animation pass samples three CC0 clips, maps shoulder, arm, hip, spine and head rotation to the field suit rig, removes source translation, and bakes four clips with authored offsets. The movement and idle clips on the destination rig are retained. The editable results are in `blends/`.

```sh
python3 production/fetch_animation.py /tmp/repurposed-motion
blender -b -t 3 --python-exit-code 1 -P "$PWD/production/infection_animation.py" -- /tmp/repurposed-motion
python3 production/infection_sound.py
python3 production/manifest.py
godot --headless --editor --path game --import
godot --headless --path game -s tests/assets.gd
godot --headless --fixed-fps 60 --path game -s tests/session.gd
```

The exported Windows game uses the included PCK and requires no asset service at runtime. Native Windows and Intel Iris Plus performance have not been verified.

## Phase 2 verification

- All 13 GLBs imported and passed the Godot asset checks. The test sampled 17 clips and verified moving, finite bone transforms. The Khronos report records validation messages in `reports/validator.txt`.
- All 30 scripted gameplay checks passed, including both routes, saving/loading, vehicle controls, interruption, and the timing of host states and rewards. The tests stage actors at interaction points.
- Five images were captured from the live infection sequence. The software OpenGL capture runner reported two texture allocations at shutdown. The exported PCK loaded both roles in a separate headless Godot process.
