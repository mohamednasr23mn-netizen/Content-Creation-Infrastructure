import type { FC } from "react";
import { Composition } from "remotion";
import { MainVideo } from "./Composition";
import type { MainVideoProps } from "./Composition";

// البيانات الافتراضية: بتظهر في المعاينة، وبتتغير من التيرمنال بـ --props
const defaultProps: MainVideoProps = {
  title: "عنوان الفيديو",
  subtitle: "سطر واحد يشرح فكرة الفيديو",
  points: ["أول نقطة في الشرح", "تاني نقطة في الشرح", "تالت نقطة في الشرح"],
};

export const RemotionRoot: FC = () => {
  return (
    <Composition
      id="Main"
      component={MainVideo}
      durationInFrames={300}
      fps={30}
      width={1080}
      height={1920}
      defaultProps={defaultProps}
    />
  );
};
