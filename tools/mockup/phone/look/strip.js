// the drag every .2 s for 5 s of play, steered by the bot
module.exports=async(pg,snap)=>{const E=(f,a)=>pg.evaluate(f,a);
 await E(()=>{toDrag();});
 for(let i=0;i<25;i++){const info=await E(()=>{for(let k=0;k<6;k++){bot(__play.game);__play.step(1/30);}const g=__play.game;return `${g.phase} jerk ${g.me.jerk.toFixed(1)} ${g.fish.mood} hearts ${g.hearts}`;});await snap(((i+1)*.2).toFixed(1)+'s '+info);}
};
