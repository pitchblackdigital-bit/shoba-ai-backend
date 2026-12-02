const json=(v:unknown,status=200)=>new Response(JSON.stringify(v),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
const allowed=(u:URL)=>u.protocol==="https:"&&!u.username&&!u.password&&!u.port&&(u.hostname==="canada.ca"||u.hostname.endsWith(".canada.ca")||u.hostname==="gc.ca"||u.hostname.endsWith(".gc.ca")||u.hostname==="ontario.ca"||u.hostname==="www.ontario.ca");
Deno.serve(async(req:Request)=>{
 const key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 const base=Deno.env.get("SUPABASE_URL");
 if(!key||!base)return json({error:"configuration"},503);
 if(req.headers.get("authorization")!=="Bearer "+key)return json({error:"forbidden"},403);
 if(req.method!=="POST")return json({error:"method"},405);
 const rpc=async(name:string,body:unknown)=>{const r=await fetch(base+"/rest/v1/rpc/"+name,{method:"POST",headers:{apikey:key,authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(body),signal:AbortSignal.timeout(10000)});if(!r.ok)throw Error("database request failed");const t=await r.text();return t?JSON.parse(t):null};
 try{
 const batch=await rpc("shoba_check_batch",{});
 let recorded=0;
 for(const row of batch.slice(0,5)){
 let status:number|null=null;let outcome="unsupported_host";
 try{const u=new URL(row.candidate_url);if(allowed(u)){
 try{const r=await fetch(u,{method:"HEAD",redirect:"manual",signal:AbortSignal.timeout(6000)});status=r.status;outcome=r.status>=300&&r.status<400?"redirect":r.ok?"reachable":"http_error";await r.body?.cancel();}catch{outcome="network_error";}
 }}catch{}
 await rpc("shoba_record_source_check",{p_dataset:row.dataset,p_row:row.source_row,p_url:row.candidate_url,p_status:status,p_outcome:outcome});recorded++;
 }
 return json({recorded,publication:false});
 }catch{return json({error:"worker failed"},500);}
});