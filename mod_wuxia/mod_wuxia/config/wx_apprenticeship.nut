// A trade is taught by working locations. An inactive or pillaged site
// keeps its ruins on the map but cannot take pupils or sell a parcel.
::Wuxia.Config.WX_Trades <- {
	Fee = 36,
	Restock = 3,
	Rows = {
		river = {
			Name = "河工", Teacher = "魏船头", Lesson = "掌缆",
			First = "“潮有潮性，绳有绳性。你先随船走几步，手上就知道了。”",
			Last = "旧缆泡透了水，沉得像一截铁。再听一回船工的号子，你已经能跟上他的步子。",
			Shops = ["harbor","fishing_huts","fishing_huts_oriental","amber_collector","salt_mine","guarded_checkpoint"]
		},
		hamlet = {
			Name = "农事", Teacher = "荆婆婆", Lesson = "识谷",
			First = "“捏一把新麦给我。眼看是金黄的，手心能告诉你，还有几分潮气。”",
			Last = "薄薄一层麦子摊开来。风一过，草屑翻飞，谷子却都留在席上。婆婆这才点了头。",
			Shops = ["wheat_fields","beekeeper","orchard","plantation","pig_farm","goat_herd","brewery","winery"]
		},
		fort = {
			Name = "巡更", Teacher = "黑山老吏", Lesson = "听更",
			First = "“这更梆一响，隔着三座岗也该有人应。怕的是风雪里，回声听着也像人。”",
			Last = "山谷里的回声还没散，你先听见一声短促的回梆，赶紧把冷透的哨卒迎进了门。",
			Shops = ["wooden_watchtower","stone_watchtower","stone_watchtower_oriental","fortified_outpost","militia_trainingcamp","militia_trainingcamp_oriental","hunters_cabin","trapper"]
		},
		peak = {
			Name = "山工", Teacher = "松溪翁", Lesson = "识木",
			First = "“摸摸这两块板。都是十年的老松木，过涧那一块，可得听过声音再挑。”",
			Last = "老师傅收了拐杖，把第一筐药篓递给你。桥板轻轻一响，一行人都走到了对岸。",
			Shops = ["herbalists_grove","gatherers_hut","mushroom_grove","lumber_camp","fletchers_hut","workshop","incense_dryer"]
		},
		oasis = {
			Name = "井工", Teacher = "青石娘", Lesson = "辨泉",
			First = "“摸到凉石头先别高兴。隔一夜来瞧，看看哪一面还挂着露。”",
			Last = "井口吊下去的空桶碰到井壁，回声里多了一声轻响。底下有水，大伙儿叫了起来。",
			Shops = ["blast_furnace","ore_smelters","surface_copper_vein","surface_iron_vein","gold_mine","peat_pit","gem_mine"]
		},
		city = {
			Name = "织造", Teacher = "陶七娘", Lesson = "理丝",
			First = "“断线不怕。看得清哪根在上哪根在下，就能把半幅云锦救回来。”",
			Last = "一幅彩绸从织机上解了下来。七娘举到透光处看了半晌，没找着那根断过的丝。",
			Shops = ["silk_farm","dye_maker","wool_spinner","dye_maker_oriental","leather_tanner","goat_herd_oriental"]
		}
	}
};
