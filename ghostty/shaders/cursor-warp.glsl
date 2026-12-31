// Zed's "cursor_animation" for Ghostty.
//
// Ported from the model in zed crates/editor/src/cursor_animation.rs (itself
// adapted from vscode-neovide-cursor, MIT, (c) 2025 LengineerC): each corner
// of the cursor follows its own critically damped spring. Corners facing the
// direction of travel arrive almost at once, the rest lag by rank, which is
// what stretches and then gathers the cursor. A shader keeps no state, so the
// spring is evaluated in closed form from rest (Zed additionally carries
// velocity across a retarget during very short moves).

const float LENGTH = 0.125;       // s, ordinary move
const float SHORT_LENGTH = 0.05;  // s, short horizontal move (typing)
const float SNAP_LENGTH = 0.02;   // s, leading corners
const float SHORT_CELLS = 8.0;    // cursor widths that still count as short

// fraction of the distance still to travel after t seconds
float remaining(float t, float len) {
    float wt = 4.0 / len * t;
    return (1.0 + wt) * exp(-wt);
}

// signed distance to the quad a-b-c-d (any winding)
float sdQuad(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d) {
    vec2 v[4] = vec2[4](a, b, c, d);
    float dist = dot(p - v[0], p - v[0]);
    float s = 1.0;
    for (int i = 0, j = 3; i < 4; j = i, i++) {
        vec2 e = v[j] - v[i];
        vec2 w = p - v[i];
        vec2 q = w - e * clamp(dot(w, e) / max(dot(e, e), 1e-6), 0.0, 1.0);
        dist = min(dist, dot(q, q));
        bvec3 k = bvec3(p.y >= v[i].y, p.y < v[j].y, e.x * w.y > e.y * w.x);
        if (all(k) || all(not(k))) s = -s;
    }
    return s * sqrt(dist);
}

// the framebuffer is linear (alpha-blending = linear-corrected) but the cursor
// color uniform arrives as sRGB; unconverted, the trail looks washed out
vec3 linearized(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord / iResolution.xy);

    float t = iTime - iTimeCursorChange;
    vec2 size = iCurrentCursor.zw;
    if (t >= 2.5 * LENGTH || size.x <= 0.0 || size.y <= 0.0) return;

    // cursor .xy is the top-left corner, y pointing up
    vec2 to = iCurrentCursor.xy + vec2(0.5, -0.5) * size;
    vec2 from = iPreviousCursor.xy + vec2(0.5, -0.5) * iPreviousCursor.zw;
    vec2 move = to - from;
    if (dot(move, move) < 0.25) return;

    vec2 cells = abs(move) / size;
    // Zed counts only same-line moves as short, but it retargets from where the
    // cursor is drawn. This starts from the previous cell, so a slow spring on
    // a held j/k jumps at every repeat: a single row is short too.
    float base = (cells.x <= SHORT_CELLS && cells.y < 1.5) ? SHORT_LENGTH : LENGTH;
    vec2 heading = normalize(move / size);

    // corner order matches Zed's (its y points down), which breaks ties
    vec2 rel[4] = vec2[4](vec2(-0.5, 0.5), vec2(0.5, 0.5),
                          vec2(0.5, -0.5), vec2(-0.5, -0.5));
    float align[4];
    for (int i = 0; i < 4; i++)
        align[i] = dot(normalize(move), normalize(rel[i] * size));

    vec2 pos[4];
    for (int i = 0; i < 4; i++) {
        int rank = 0; // 0 = most trailing
        for (int j = 0; j < 4; j++)
            if (align[j] < align[i] - 1e-4 || (abs(align[j] - align[i]) <= 1e-4 && j < i))
                rank++;
        float factor = rank == 0 ? 1.0 : rank == 1 ? 0.9 : rank == 2 ? 0.5 : 0.3;
        float len = dot(heading, normalize(rel[i])) > 0.5 ? SNAP_LENGTH : base * factor;
        vec2 target = to + rel[i] * size;
        vec2 start = from + rel[i] * iPreviousCursor.zw;
        pos[i] = target - (target - start) * remaining(t, len);
    }

    float quad = sdQuad(fragCoord, pos[0], pos[1], pos[2], pos[3]);
    float alpha = clamp(0.5 - quad, 0.0, 1.0) * iCurrentCursorColor.a;

    vec4 trail = vec4(linearized(iCurrentCursorColor.rgb), 1.0);
    vec2 d = abs(fragCoord - to) - 0.5 * size;

    if (max(d.x, d.y) > 0.0) {
        fragColor = mix(fragColor, trail, alpha);
        return;
    }

    // Destination cell: Ghostty has already drawn the cursor there. Like Zed,
    // show it only where the moving cursor has arrived; elsewhere repaint the
    // cell as if empty of it, keeping the glyph in text color. The background
    // is sampled beside the cell (cursorline and other cell colors differ).
    vec4 under = texture(iChannel0,
        (to + vec2(-0.5, 0.5) * size + vec2(-1.0, -1.0)) / iResolution.xy);
    vec3 axis = linearized(iCursorText) - trail.rgb;
    float glyph = clamp(dot(fragColor.rgb - trail.rgb, axis)
                        / max(dot(axis, axis), 1e-6), 0.0, 1.0);
    vec3 offAxis = fragColor.rgb - trail.rgb - axis * glyph;
    if (dot(offAxis, offAxis) > 0.01) return; // not cursor pixels
    vec4 hidden = mix(under, vec4(linearized(iForegroundColor), 1.0), glyph);
    fragColor = mix(hidden, fragColor, alpha);
}
