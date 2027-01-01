const fs=require('node:fs'),path=require('node:path'),validator=require('gltf-validator')
async function run(){
 const models=path.resolve(__dirname,'../game/models')
 for(const f of fs.readdirSync(models).filter(x=>x.endsWith('.glb'))){
  const report=await validator.validateBytes(new Uint8Array(fs.readFileSync(path.join(models,f))),{uri:f,maxIssues:10000})
  const {numErrors,numWarnings,messages}=report.issues
  console.log(f, 'errors:',numErrors,'warnings:',numWarnings, [...new Set(messages.filter(x=>x.severity<2).map(x=>x.code))].join(','))
  if(numErrors){console.log(messages.find(x=>x.severity===0));process.exitCode=1}
 }
}
run().catch(e=>{console.error(e);process.exitCode=1})
