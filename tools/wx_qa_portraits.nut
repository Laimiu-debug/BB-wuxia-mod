// Only tactical entity IDs and callback names, never arguments or locals.
local portraitTrace=function()
{
	if (!("getstackinfos" in getroottable())) return "";
	local trace="";
	for (local i=2;i<10;++i)
	{
		local row=::getstackinfos(i);
		if(row==null) break;
		if("func" in row && row.func!=null) trace+=" "+row.func;
	}
	return trace;
};
mod.hook("scripts/entity/tactical/actor",function(q)
{
	q.getImagePath = @(__original) function()
	{
		local path=__original();
		if(path.find("tacticalentity(")==0)
			::logInfo("[WX-PORTRAIT] path "+path+" hp="+this.getHitpoints()+" live="+this.isAlive()+" dying="+this.m.IsDying+portraitTrace());
		return path;
	};
	q.onDeath = @(__original) function(k,s,t,f)
	{
		::logInfo("[WX-PORTRAIT] death "+this.getID()+" last="+this.m.ContentID);
		return __original(k,s,t,f);
	};
});

// The player overrides getImagePath with an optional array.
mod.hook("scripts/entity/tactical/player",function(q)
{
	q.getImagePath = @(__original) function(layers=[])
	{
		local path=__original(layers);
		if(path.find("tacticalentity(")==0)
			::logInfo("[WX-PORTRAIT] player "+path+" hp="+this.getHitpoints()+" live="+this.isAlive()+" dying="+this.m.IsDying+portraitTrace());
		return path;
	};
	q.onDeath = @(__original) function(k,s,t,f)
	{
		::logInfo("[WX-PORTRAIT] fallen "+this.getID()+" last="+this.m.ContentID);
		return __original(k,s,t,f);
	};
});
// Distinguish a fresh ContentID from a real change to the visible frame.
// Keep the key here only for comparison. No names or paths from the player profile.
mod.hook("scripts/ui/screens/tactical/modules/turn_sequence_bar/turn_sequence_bar",function(q)
{
	local last={};
	q.convertEntityToUIData = @(__original) function(a,finalSlot=false)
	{
		local data=__original(a,finalSlot);
		if(data!=null && ("wxPortraitFrame" in data) && ("imagePath" in data))
		{
			local id=data.id;
			if(id in last && data.imagePath!=last[id].path)
			{
				local same=data.wxPortraitFrame==last[id].key;
				::logInfo("[WX-PORTRAIT] refresh "+id+" same="+same);
			}
			last[id] <- {key=data.wxPortraitFrame,path=data.imagePath};
		}
		return data;
	};
	q.onQueryEntity = @(__original) function(id)
	{
		local result=__original(id);
		::logInfo("[WX-PORTRAIT] query "+id+" ok="+(result!=null));
		return result;
	};
});
