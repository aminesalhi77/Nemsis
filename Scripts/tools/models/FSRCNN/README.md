# FSRCNN x2 model provenance

`FSRCNN_x2.pb` is the pretrained model from
https://github.com/Saafke/FSRCNN_Tensorflow at commit
`6a4812c4ef1c4f5947d79beafa32a05a6eb4a94d`, file
`models/FSRCNN_x2.pb`. Upstream declares Apache License 2.0; the full upstream
license is included in `LICENSE`. The upstream README states training used T91
and General100. No training dataset is included here.

SHA-256: `366b33f0084c7b3f2bf6724f0a2c77bca94fcec9d7b6d72389d330073b380d5c`.
Used offline with OpenCV's `dnn_superres` by
`Scripts/tools/upscale_floating_island_candidate.py`. OpenCV is a separate
third-party dependency and is not bundled here. This model estimates detail;
it does not recover genuine missing source detail.
