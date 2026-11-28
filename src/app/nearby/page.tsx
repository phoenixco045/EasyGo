import Link from "next/link";
import { MapPin } from "lucide-react";
export default function NearbyPage(){return <main className="listing-page"><div className="app-top"><Link className="brand" href="/">easygo<span className="brand-dot">.</span></Link><Link href="/vehicles">All vehicles ↗</Link></div><div className="listing-wrap"><div className="eyebrow"><span/> NEAR YOUR LOCATION</div><h1>Find a ride <em>nearby.</em></h1><p className="dashboard-sub">Share your location to discover approved vehicles around you. Your location is used for this search only.</p><NearbySearch/></div></main>}
import { NearbySearch } from "@/components/nearby-search";
