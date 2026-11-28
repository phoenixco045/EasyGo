import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "EasyGo Rentals | Find your ride, your way", description: "Discover and book cars, vans, SUVs and buses across Sri Lanka." };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
