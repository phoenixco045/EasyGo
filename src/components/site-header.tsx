"use client";
import Link from "next/link";
import { useState } from "react";
import { CarFront, Menu, X } from "lucide-react";
export function SiteHeader(){const [open,setOpen]=useState(false);return <header className="topbar"><Link className="brand" href="/"><span className="brand-mark"><CarFront size={22}/></span><span>easygo<span className="brand-dot">.</span><small>RENTALS</small></span></Link><nav className={open?"nav nav-open":"nav"}><Link href="/vehicles" onClick={()=>setOpen(false)}>Explore vehicles</Link><a href="/#how" onClick={()=>setOpen(false)}>How it works</a><a href="/#owners" onClick={()=>setOpen(false)}>List your vehicle</a></nav><div className="header-actions"><Link className="text-btn login" href="/login">Log in</Link><Link className="owner-btn" href="/signup?role=owner">Become a host ↗</Link><button className="menu-btn" aria-label="Toggle menu" onClick={()=>setOpen(!open)}>{open?<X/>:<Menu/>}</button></div></header>}
