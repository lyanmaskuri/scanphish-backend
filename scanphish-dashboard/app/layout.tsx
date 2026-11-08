import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "ScanPhish Tank - Real-time Phishing Submissions",
  description: "Live community submissions of suspected phishing threats and malicious links.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en">
      <body className="antialiased min-h-screen bg-slate-50">{children}</body>
    </html>
  );
}
