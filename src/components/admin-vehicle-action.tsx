"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
export function AdminVehicleAction({id,status}:{id:string;status:string}){const [busy,setBusy]=useState(false),[error,setError]=useState("");const router=useRouter();async function set(next:string){setBusy(true);setError("");try{const supabase=createClient();const {error}=await supabase.rpc("easygo_review_vehicle",{p_vehicle_id:id,p_status:next});if(error)throw error;router.refresh();}catch(e){setError(e instanceof Error?e.message:"Unable to update listing.");}finally{setBusy(false)}}return <div className="booking-actions">{status!=="approved"&&<button disabled={busy} onClick={()=>set("approved")}>Approve</button>}{status!=="rejected"&&<button disabled={busy} className="reject-btn" onClick={()=>set("rejected")}>Reject</button>}{error&&<small className="form-error">{error}</small>}</div>}
