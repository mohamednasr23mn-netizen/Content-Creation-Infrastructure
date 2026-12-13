import type { CSSProperties, ReactNode } from "react";
import {
  AbsoluteFill,
  interpolate,
  Sequence,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

export type MainVideoProps = {
  title: string;
  subtitle: string;
  points: string[];
};

// ستايل الصفحة: طول وعرض 1080x1920 (ريلز)، نص من اليمين للشمال، وخط عربي
const page: CSSProperties = {
  direction: "rtl",
  fontFamily: "'Noto Naskh Arabic', 'Tahoma', 'Arial', sans-serif",
  color: "#f7f4ee",
  backgroundColor: "#101014",
  padding: 90,
  justifyContent: "center",
  alignItems: "center",
  textAlign: "center",
  gap: 28,
};

// حركة الظهور: العنصر بيطلع من تحت وبيظهر بالتدريج
const FadeUp = ({
  children,
  delay = 0,
}: {
  children: ReactNode;
  delay?: number;
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const progress = spring({ frame: frame - delay, fps, config: { damping: 200 } });

  return (
    <div
      style={{
        opacity: interpolate(progress, [0, 1], [0, 1]),
        transform: `translateY(${interpolate(progress, [0, 1], [50, 0])}px)`,
      }}
    >
      {children}
    </div>
  );
};

const TitleScene = ({ title, subtitle }: { title: string; subtitle: string }) => {
  const frame = useCurrentFrame();
  const glow = interpolate(frame, [0, 90], [0.12, 0.4]);

  return (
    <AbsoluteFill style={page}>
      <AbsoluteFill
        style={{
          background: `radial-gradient(circle at 50% 35%, rgba(255,190,110,${glow}), transparent 60%)`,
        }}
      />
      <FadeUp delay={4}>
        <h1 style={{ fontSize: 96, margin: 0, lineHeight: 1.25 }}>{title}</h1>
      </FadeUp>
      <FadeUp delay={20}>
        <p style={{ fontSize: 44, margin: 0, opacity: 0.8 }}>{subtitle}</p>
      </FadeUp>
    </AbsoluteFill>
  );
};

const PointsScene = ({ points }: { points: string[] }) => {
  return (
    <AbsoluteFill style={{ ...page, alignItems: "flex-start", textAlign: "right" }}>
      {points.map((point, index) => (
        <FadeUp key={point} delay={index * 16}>
          <p style={{ fontSize: 56, margin: 0, lineHeight: 1.4 }}>
            <span style={{ color: "#ffbe6e", marginLeft: 18 }}>•</span>
            {point}
          </p>
        </FadeUp>
      ))}
    </AbsoluteFill>
  );
};

const OutroScene = ({ text }: { text: string }) => {
  const frame = useCurrentFrame();
  const opacity = interpolate(frame, [0, 20, 70, 90], [0, 1, 1, 0], {
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={page}>
      <div style={{ opacity, fontSize: 64, lineHeight: 1.4 }}>{text}</div>
    </AbsoluteFill>
  );
};

// الفيديو كله: 300 إطار = 10 ثواني على 30 إطار في الثانية
// 90 إطار عنوان + 120 إطار نقاط + 90 إطار خاتمة
export const MainVideo = ({ title, subtitle, points }: MainVideoProps) => {
  return (
    <AbsoluteFill style={{ backgroundColor: "#101014" }}>
      <Sequence from={0} durationInFrames={90}>
        <TitleScene title={title} subtitle={subtitle} />
      </Sequence>
      <Sequence from={90} durationInFrames={120}>
        <PointsScene points={points} />
      </Sequence>
      <Sequence from={210} durationInFrames={90}>
        <OutroScene text={subtitle} />
      </Sequence>
    </AbsoluteFill>
  );
};
