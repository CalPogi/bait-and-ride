module.exports=async(pg,snap)=>{const E=(f,a)=>pg.evaluate(f,a);
 for(const f of ['clownfish','blue-tang','orca','golden-turtle']){await E((f)=>{toDrag();go(30);const g=__play.game;g.show=f;g.left=.001;g.len=1;go(400,g=>g.phase==='land');go(14);},f);await snap(f+' .5');await E(()=>go(22));await snap(f+' 1.2');await E(()=>go(40));await snap(f+' 2.5');}
};
