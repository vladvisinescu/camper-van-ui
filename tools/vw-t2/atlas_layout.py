"""Validate runtime atlas alignment against the authoring tier used by READY UVs.

The independent box-filter reference tolerates resampling details but rejects
shifted, flipped or stale layouts. This is an artifact check, not a game render.
"""
from PIL import Image
import numpy as np


def check_atlas(source, runtime, appearance_lock=None, contact_ao=None):
    with Image.open(source / 'textures/T2_Albedo_4k.png') as image:
        reference = np.array(image.convert('RGBA').resize((2048, 2048), Image.Resampling.BOX)).astype(np.int16)
    if appearance_lock:
        from appearance import load_inputs, enhance
        style, semantic, ao, palette, guards = load_inputs(source, appearance_lock, contact_ao,
                                                   ao_filter=Image.Resampling.BOX)
        reference = np.array(enhance(Image.fromarray(reference.astype(np.uint8)), semantic, ao,
                                     palette, style['settings'], guards)[0]).astype(np.int16)
    with Image.open(runtime) as image:
        assert image.size == (2048, 2048), 'Runtime atlas must remain 2K'
        # Runtime PNG rows use the opposite origin from the authoring tier.
        actual = np.array(image.convert('RGBA'))[::-1].astype(np.int16)
    gutter = actual[-8:, :8]
    assert (gutter[:, :, :3] == 0).all() and (gutter[:, :, 3] == 255).all(), 'Blackout shell texel must be opaque black'
    error = np.abs(actual - reference)
    mean = float(error.mean())
    displaced = float((error[:, :, :3].max(axis=2) > 40).mean())
    assert mean < 2 and displaced < .005, (
        'Atlas layout differs from READY 4K source: mean error %.3f, displaced %.2f%%'
        % (mean, displaced * 100))
    return dict(mean_channel_error=mean, displaced_fraction=displaced,
                reference='READY-aligned 4K albedo; independent box downsample',
                native_render=False)
