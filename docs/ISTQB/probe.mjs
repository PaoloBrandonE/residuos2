import {mock} from 'node:test'
import assert from 'node:assert/strict'
const base='../../backend/src/'
let row,calls,fail
const db={from(t){calls.push(t);return this},insert(x){row=x;return this},upsert(x,o){row=x;calls.push(o.onConflict);return this},single(){return {data:row,error:null}},data:[]}
for(const k of ['select','order','limit','eq','gte','lte'])db[k]=function(...a){calls.push([k,...a]);return this}
mock.module(base+'config/supabase.js',{namedExports:{getSupabase:()=>db}})
mock.module(base+'services/geofence.service.js',{namedExports:{evaluarGeocercasRecolector:()=>{calls.push('geo');if(fail)throw Error('simulado');return {}}}})
const r=await import(base+'controllers/recoleccion.controller.js'),u=await import(base+'controllers/recolector.controller.js'),e=await import(base+'middleware/error.middleware.js')
console.log=console.error=()=>{}
let n=0
async function run(fn,body,status,code){
 calls=[];row=null;let out
 const req={user:{id:'U1'},body,query:body},res={status(s){this.s=s;return this},json(x){out=x}}
 await fn(req,res,err=>e.errorHandler(err,req,res))
 process.stdout.write(JSON.stringify([++n,body,res.s,out.error?.code,row?.peso_kg??row?.latitud,row?.registrado_por,calls])+'\n')
 assert.equal(res.s,status);assert.equal(out.error?.code,code)
 if(code)assert.equal(calls.length,0)
}
for(const tipoResiduo of ['Organicos','Plasticos','Papel y Carton','Metales','Vidrio','Otros','PlÃ¡sticos','Textiles'])await run(r.createRecoleccion,{tipoResiduo,pesoKg:2},n<6?201:400,n<6?undefined:'INVALID_TIPO_RESIDUO')
for(const pesoKg of [-1,0,'abc',undefined,0.001,0.01,'2',true])await run(r.createRecoleccion,{tipoResiduo:'Vidrio',pesoKg,registradoPor:'U2'},n<12?400:201,n<12?'INVALID_PESO':undefined)
await run(r.listRecolecciones,{idRuta:'1',idUnidad:'2',desde:'2026-05-10',hasta:'2026-05-11'},200)
for(const [latitud,longitud,code] of [[90,180],[-90,-180],[90.01,0,'INVALID_COORDINATES'],[0,-180.01,'INVALID_COORDINATES'],[undefined,0,'LOCATION_REQUIRED'],[null,0],['',0],[1,2]]){
fail=latitud===1;await run(u.registrarUbicacion,{latitud,longitud},code?400:200,code)
}
