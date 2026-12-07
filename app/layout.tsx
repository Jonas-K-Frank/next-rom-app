import type { Metadata, Viewport } from "next";
import Script from "next/script";
import { Inter, JetBrains_Mono } from "next/font/google";
import localFont from "next/font/local";
import { SiteHeader } from "@/components/site-header";
import "./globals.css";

const inter = Inter({
  variable: "--font-sans",
  subsets: ["latin", "latin-ext"],
});

const jetbrainsMono = JetBrains_Mono({
  variable: "--font-mono",
  subsets: ["latin", "latin-ext"],
});

// Decorativ brand-font ("Romkataloget" i hero'en). Manuelt subsettet med
// fonttools til KUN de anvendte tegn: 203 KB (Google Fonts latin-subset)
// -> 30 KB (app/fonts/fredericka.woff2). Se projekt-loggen 2026-12-06.
const fredericka = localFont({
  src: "./fonts/fredericka.woff2",
  variable: "--font-fredericka",
  weight: "400",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Romkataloget | Danmarks store rom-katalog",
  description:
    "Rom fra 10 danske online forhandlere, samlet ét sted. Priser, prishistorik og lagerstatus.",
  // Domænet romkataloget.dk er koblet på - søgemaskiner må indeksere.
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  // Ingen maximumScale/userScalable-begrænsning: brugerzoom er en
  // tilgængelighedsrettighed (WCAG), især på mobile priser i tabeller.
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html
      lang="da"
      className={`${inter.variable} ${jetbrainsMono.variable} ${fredericka.variable} h-full antialiased`}
    >
      <body className="min-h-full flex flex-col bg-background text-foreground">
        {/* GA4 direkte (G-NXYKD7P91T) — uden GTM-mellemmand.
            GTM-containeren (GTM-MVMZWDCW) var kun brugt til GA4 og er
            udgået: gtag.js lastes efter sidens første rendering
            (afterInteractive) og blokerer aldrig LCP. */}
        <Script
          src="https://www.googletagmanager.com/gtag/js?id=G-NXYKD7P91T"
          strategy="afterInteractive"
        />
        <Script id="ga4-init" strategy="afterInteractive">
          {`
            window.dataLayer = window.dataLayer || [];
            function gtag(){dataLayer.push(arguments);}
            gtag('js', new Date());
            gtag('config', 'G-NXYKD7P91T');
          `}
        </Script>
        {/* Slank topmenu (brand + navigation) — fælles for alle sider.
            Ikke sticky: forsiden har allerede en sticky søgebar. */}
        <SiteHeader />
        {children}
      </body>
    </html>
  );
}
