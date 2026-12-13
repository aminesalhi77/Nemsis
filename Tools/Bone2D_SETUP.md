# Optional animation editor

`Tools/Bone2D` is a Git submodule pinned to the upstream [Bone 2D editor](https://github.com/iamgatz/Bone-2D) at `b8e4210bba9824dd15b2f69cf0af61443557b239`. Its code is MIT licensed; its name, branding and certain demo art have separate reserved rights. See the upstream `LICENSE`, `NOTICE` and `TRADEMARK.md`. This project is not affiliated with or endorsed by its authors.

The editor is a development tool, not a Nemsis runtime dependency. To fetch the exact pinned source after pulling this repository:

```bash
git submodule update --init -- Tools/Bone2D
cd Tools/Bone2D
npm ci --ignore-scripts
npm run dev
```

Follow the URL printed by the editor. The installation needs Node.js and internet access for the submodule and npm packages. The standalone wizard HTML preview needs neither.

Spine-format export does not grant a license for the separately licensed Spine runtime. No Spine runtime has been added to Nemsis. The editor also supports image-sequence exports, but a Godot import pipeline has not been validated.
