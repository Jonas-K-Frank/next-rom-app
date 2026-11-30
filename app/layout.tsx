import type { Metadata, Viewport } from "next";
import Script from "next/script";
import { Inter, JetBrains_Mono } from "next/font/google";
import "./globals.css";

const inter = Inter({
  variable: "--font-sans",
  subsets: ["latin", "latin-ext"],
});

const jetbrainsMono = JetBrains_Mono({
  variable: "--font-mono",
  subsets: ["latin", "latin-ext"],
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
      className={`${inter.variable} ${jetbrainsMono.variable} h-full antialiased`}
    >
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link href="https://fonts.googleapis.com/css2?family=Fredericka+the+Great&display=swap" rel="stylesheet" />
      </head>
      <body className="min-h-full flex flex-col bg-background text-foreground">
        {/* Google Tag Manager (GTM-MVMZWDCW) — GA4 via GTM.
            afterInteractive: indlæses først efter siden er klar, så
            GTM aldrig blokerer LCP. */}
        <Script id="gtm-init" strategy="afterInteractive">
          {`(function(w,d,s,l,i){w[l]=w[l]||[];w[l].push({'gtm.start':new Date().getTime(),event:'gtm.js'});var f=d.getElementsByTagName(s)[0],j=d.createElement(s),dl=l!='dataLayer'?'&l='+l:'';j.async=true;j.src='https://www.googletagmanager.com/gtm.js?id='+i+dl;f.parentNode.insertBefore(j,f);})(window,document,'script','dataLayer','GTM-MVMZWDCW');`}
        </Script>
        {/* GTM-noscript: fanger besøg uden JavaScript (fx nogle bots
            og browsere med JS slået fra) */}
        <noscript>
          <iframe
            src="https://www.googletagmanager.com/ns.html?id=GTM-MVMZWDCW"
            height="0"
            width="0"
            style={{ display: "none", visibility: "hidden" }}
          />
        </noscript>
        {children}
      </body>
    </html>
  );
}
