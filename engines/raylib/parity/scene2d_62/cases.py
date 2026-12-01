"""scene2d_62: the 2D scene of the shapes helix-raylib takes from raylib 6.2 (docs/DECISIONS.md 24), a call a line (shared/gen.py's
syntax), between scene.c.in's and Main.hx.in's ClearBackground and the frame's end: the circles, sectors, rings, rectangle and polygon
outlines, rounded rectangles, triangles and spline ends 6.2 fixed. spline2 and spline3 are point arrays and cam a 2D camera, created
there."""

CASES = [
    'DrawCircle(340, 30, 20, RED);',
    'DrawCircleV(V2(390, 30), 15, MAROON);',
    'DrawCircleSector(V2(440, 30), 20, 0, 270, 12, GREEN);',
    'DrawCircleSector(V2(490, 30), 20, 300, 30, 8, LIME);',
    'DrawCircleSector(V2(30, 30), 25, 0, 90, 0, DARKGREEN);',
    'DrawCircleSectorLines(V2(540, 30), 20, 45, 200, 10, DARKBLUE);',
    'DrawCircleSectorLines(V2(90, 30), 20, 0, 360, 24, DARKBLUE);',
    'DrawRing(V2(180, 90), 10, 25, 0, 360, 24, SKYBLUE);',
    'DrawRing(V2(240, 90), 10, 25, 200, 20, 12, BLUE);',
    'DrawRingLines(V2(300, 90), 10, 25, 30, 300, 12, DARKGRAY);',
    'DrawRingLines(V2(140, 30), 10, 20, 0, 360, 24, DARKGRAY);',
    'DrawRectangleLines(680, 70, 40, 40, BLACK);',
    'DrawRectangleLines(740, 20, 1, 1, BLACK);',
    'DrawRectangleLinesEx(R(730, 70, 50, 40), 5, MAROON);',
    'DrawRectangleLinesEx(R(620, 20, 30, 16), 12, MAROON);',
    'DrawRectangleLinesEx(R(670, 20, 40, 20), -4, ORANGE);',
    'DrawRectangleRounded(R(10, 130, 80, 50), 0.4, 6, VIOLET);',
    'DrawRectangleRounded(R(10, 70, 60, 40), 0.7, 2, PURPLE);',
    'DrawRectangleRoundedLines(R(100, 130, 80, 50), 0.4, 6, DARKBLUE);',
    'DrawRectangleRoundedLines(R(80, 70, 60, 40), 0.7, 0, DARKBLUE);',
    'DrawTriangle(V2(300, 130), V2(290, 180), V2(340, 180), GOLD);',
    'DrawTriangle(V2(350, 130), V2(400, 180), V2(350, 180), RED);',
    'DrawPolyLinesEx(V2(720, 155), 7, 25, 10, 4, DARKGREEN);',
    'DrawPolyLinesEx(V2(650, 155), 6, 20, 0, -4, GREEN);',
    'DrawSplineBasis(spline2, 5, 3, BLUE);',
    'DrawSplineCatmullRom(spline3, 5, 3, GREEN);',
    'BeginMode2D(cam); DrawRectangleLines(-10, -4, 20, 8, RED); EndMode2D();',
]
