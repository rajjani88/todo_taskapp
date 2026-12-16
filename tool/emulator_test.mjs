import assert from 'node:assert/strict';
const auth='http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:';
async function account(name,method='signUp',password='test-password',expected=200){
 const response=await fetch(auth+method+'?key=demo-api-key',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email:name+'@example.com',password,returnSecureToken:true})});
 assert.equal(response.status,expected);
 return response.json();
}
const name='worker'+Date.now();
const owner=await account(name);
const other=await account(name+'b');
await account(name,'signInWithPassword','bad-password',400);
const login=await account(name,'signInWithPassword');
const url='http://127.0.0.1:8080/v1/projects/demo-gigday/databases/(default)/documents/users/'+owner.localId+'/tasks/job';
async function request(user,method,expected,fields){
 const result=await fetch(url,{method,headers:{Authorization:'Bearer '+user.idToken,'Content-Type':'application/json'},body:fields&&JSON.stringify({fields})});
 assert.equal(result.status,expected,await result.text());
}
const fields={title:{stringValue:'Pickup'},description:{stringValue:''},due:{stringValue:'2026-12-16'},priority:{stringValue:'low'},done:{booleanValue:false}};
await request(login,'PATCH',200,fields);
await request(login,'GET',200);
await request(other,'GET',403);
await request(other,'PATCH',403,fields);
await request(login,'PATCH',403,{...fields,title:{stringValue:'  '}});
await request(login,'PATCH',403,{...fields,due:{stringValue:'2026-13-34'}});
const listUrl = url.slice(0, -4) + '?orderBy=due';
for (const [user, status] of [[login, 200], [other, 403]]) {
  const list = await fetch(listUrl, {headers: {Authorization: 'Bearer ' + user.idToken}});
  assert.equal(list.status, status);
}
await request(other,'DELETE',403);
await request(login,'PATCH',403,{...fields,priority:{stringValue:'invalid'}});
await request(login,'PATCH',200,{...fields,done:{booleanValue:true}});
await request(login,'PATCH',200,{...fields,title:{stringValue:'Updated'},done:{booleanValue:false}});
await request(login,'DELETE',200);
await request(login,'GET',404);
console.log('Auth, CRUD, validation and isolation passed');

async function resetRequest(method, body) {
  const result = await fetch(auth + method + '?key=demo-api-key', {
    method: 'POST',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify(body),
  });
  assert.equal(result.status, 200, await result.text());
}
const email = name + '@example.com';
await resetRequest('sendOobCode', {requestType: 'PASSWORD_RESET', email});
const codes = await fetch('http://127.0.0.1:9099/emulator/v1/projects/demo-gigday/oobCodes');
const {oobCodes} = await codes.json();
const code = oobCodes.find(entry => entry.email === email);
assert.ok(code?.oobCode);
await resetRequest('resetPassword', {oobCode: code.oobCode, newPassword: 'changed-password'});
await account(name, 'signInWithPassword', 'test-password', 400);
await account(name, 'signInWithPassword', 'changed-password');
console.log('Password reset and login with changed credentials passed');
