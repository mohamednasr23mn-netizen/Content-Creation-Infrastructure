"""مشهدين صغيرين بـ Manim: عدّاد أرقام، وخريطة بمسار بيتحرك.

التشغيل:
    manim -pql scene.py Counter
    manim -pql scene.py RouteMap
    manim -qh -t scene.py Counter      # بخلفية شفافة للتركيب فوق فيديو

غيّر الأرقام والأسماء والمدن من الثوابت اللي تحت، ومش محتاج تلمس باقي الكود.
"""

from manim import *

# ===== عدّاد الأرقام =====
TARGET = 1_200_000          # الرقم اللي العدّاد بيوصله
COUNTER_TITLE = "Views this month"
COUNTER_COLOR = YELLOW

# ===== الخريطة =====
# النقط بالنسبة لمركز الشاشة، والمسار بيمشي عليها بالترتيب
CITIES = [
    ("Alexandria", [-1.0, 2.4, 0]),
    ("Cairo", [0.2, 1.0, 0]),
    ("Luxor", [0.9, -1.2, 0]),
    ("Aswan", [1.2, -2.6, 0]),
]


class Counter(Scene):
    """رقم بيعد من صفر للرقم النهائي، وتحته شريط بيكبر مع الرقم."""

    def construct(self):
        title = Text(COUNTER_TITLE, font_size=36).to_edge(UP, buff=0.8)

        value = ValueTracker(0)

        # الدالة دي بتتنفذ كل إطار، فالرقم بيتحدث مع قيمة الـ tracker
        number = always_redraw(
            lambda: DecimalNumber(
                value.get_value(),
                num_decimal_places=0,
                group_with_commas=True,
            )
            .scale(1.8)
            .set_color(COUNTER_COLOR)
        )

        def make_bar():
            ratio = max(value.get_value() / TARGET, 0.01)
            return (
                Rectangle(
                    width=6 * ratio,
                    height=0.16,
                    fill_color=COUNTER_COLOR,
                    fill_opacity=0.85,
                    stroke_width=0,
                )
                .next_to(number, DOWN, buff=0.8)
                .align_to(number, LEFT)
            )

        bar = always_redraw(make_bar)

        self.play(Write(title), FadeIn(number), run_time=1.2)
        self.play(
            value.animate.set_value(TARGET),
            run_time=4,
            rate_func=rush_from,
        )
        self.play(FadeIn(bar), run_time=0.6)
        self.wait(1)


class RouteMap(Scene):
    """خريطة مبسطة: نقط للمدن، ومسار بيترسم، ونقطة بتمشي عليه."""

    def construct(self):
        land = RoundedRectangle(
            corner_radius=0.6,
            width=6.2,
            height=7.6,
            stroke_color=BLUE_C,
            stroke_width=2,
            fill_color=BLUE_E,
            fill_opacity=0.15,
        )

        points = [np.array(p) for _, p in CITIES]
        names = [name for name, _ in CITIES]

        dots = VGroup(*[Dot(p, radius=0.08, color=YELLOW) for p in points])
        labels = VGroup(
            *[
                Text(name, font_size=24).next_to(dot, RIGHT, buff=0.15)
                for name, dot in zip(names, dots)
            ]
        )

        route = VMobject(color=RED, stroke_width=4)
        route.set_points_smoothly(points)

        tracer = Dot(route.get_start(), radius=0.12, color=RED)

        self.play(
            FadeIn(land),
            LaggedStart(*[GrowFromCenter(d) for d in dots], lag_ratio=0.15),
            run_time=1.2,
        )
        self.play(Write(labels), run_time=1)
        self.play(Create(route), run_time=1.5)
        self.play(MoveAlongPath(tracer, route), run_time=3.5, rate_func=linear)
        self.wait(0.8)
