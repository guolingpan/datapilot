

insert overwrite ads.ads_bi_strategy_conversion_income_1d partition (${common_var})
with base_user as (

select a.dt,
a.monetization_id,
a.audience_id,
a.user_id,
country_code,
app_language,
app_version
from (
select 
a.dt,
a.monetization_id,
a.audience_id,
a.user_id,
ifnull(cast(parse_json(a.event_extra) -> 'countryCode' as string),'')  as country_code,
ifnull(cast(parse_json(a.event_extra) -> 'language' as string),'')  as app_language,
ifnull(cast(parse_json(a.event_extra) -> 'version' as string),'') as app_version ,
event_time
from 
dwd.dwd_flow_app_audiences_event_view a 
where  dt>=date_add('${date_var}', -30) and dt<='${date_var}'
) a 
qualify row_number()over(partition by dt,
monetization_id,
audience_id,
user_id,
country_code,
app_language,
app_version order by event_time desc )=1 

) ,

--  收入以及新增注册用户数
 pay as (
select a.dt ,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
count(distinct if(a.dt=b.dt,a.user_id,null)) as reg_unt,
count(distinct if(a.dt=c.dt, c.user_id,null)) as pay_unt, --  当日付费人数
sum(if(a.dt=c.dt, c.pay_amt,0)) as pay_amt, -- 当日收入
--   当日策略下的新增用户带来的收入----
count(distinct if(a.dt=c.dt and c.is_new=1, c.user_id,null)) as D0_reg_pay_unt,
 sum( if(a.dt=c.dt and c.is_new=1, c.pay_amt,null)) as D0_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 0, sum(if(c.dt<=date_add(a.dt,1)and c.is_new=1 ,c.pay_amt ,0)),0)as D1_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 1, sum(if(c.dt<=date_add(a.dt,2)and c.is_new=1,c.pay_amt ,0)),0) as D2_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 2, sum(if(c.dt<=date_add(a.dt,3)and c.is_new=1,c.pay_amt ,0)),0) as D3_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 3, sum(if(c.dt<=date_add(a.dt,4)and c.is_new=1,c.pay_amt ,0)),0) as D4_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 4, sum(if(c.dt<=date_add(a.dt,5)and c.is_new=1,c.pay_amt ,0)),0) as D5_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 5, sum(if(c.dt<=date_add(a.dt,6)and c.is_new=1,c.pay_amt ,0)),0) as D6_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 6, sum(if(c.dt<=date_add(a.dt,7)and c.is_new=1,c.pay_amt ,0)),0) as D7_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 7, sum(if(c.dt<=date_add(a.dt,8)and c.is_new=1,c.pay_amt ,0)),0) as D8_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 8, sum(if(c.dt<=date_add(a.dt,9)and c.is_new=1,c.pay_amt ,0)),0) as D9_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 9,  sum(if(c.dt<=date_add(a.dt,10)and c.is_new=1,c.pay_amt ,0)),0) as D10_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 10,  sum(if(c.dt<=date_add(a.dt,11)and c.is_new=1,c.pay_amt ,0)),0)  as D11_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 11,  sum(if(c.dt<=date_add(a.dt,12)and c.is_new=1,c.pay_amt ,0)),0)  as D12_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 12,  sum(if(c.dt<=date_add(a.dt,13)and c.is_new=1,c.pay_amt ,0)),0)  as D13_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 13,  sum(if(c.dt<=date_add(a.dt,14)and c.is_new=1,c.pay_amt ,0)),0)  as D14_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 14,  sum(if(c.dt<=date_add(a.dt,15)and c.is_new=1,c.pay_amt ,0)),0)  as D15_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 15,  sum(if(c.dt<=date_add(a.dt,16)and c.is_new=1,c.pay_amt ,0)),0)  as D16_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 16,  sum(if(c.dt<=date_add(a.dt,17)and c.is_new=1,c.pay_amt ,0)),0)  as D17_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 17,  sum(if(c.dt<=date_add(a.dt,18)and c.is_new=1,c.pay_amt ,0)),0)  as D18_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 18,  sum(if(c.dt<=date_add(a.dt,19)and c.is_new=1,c.pay_amt ,0)),0)  as D19_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 19,  sum(if(c.dt<=date_add(a.dt,20)and c.is_new=1,c.pay_amt ,0)),0)  as D20_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 20,  sum(if(c.dt<=date_add(a.dt,21)and c.is_new=1,c.pay_amt ,0)),0)  as D21_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 21,  sum(if(c.dt<=date_add(a.dt,22)and c.is_new=1,c.pay_amt ,0)),0)  as D22_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 22,  sum(if(c.dt<=date_add(a.dt,23)and c.is_new=1,c.pay_amt ,0)),0)  as D23_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 23,  sum(if(c.dt<=date_add(a.dt,24)and c.is_new=1,c.pay_amt ,0)),0)  as D24_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 24,  sum(if(c.dt<=date_add(a.dt,25)and c.is_new=1,c.pay_amt ,0)),0)  as D25_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 25,  sum(if(c.dt<=date_add(a.dt,26)and c.is_new=1,c.pay_amt ,0)),0)  as D26_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 26,  sum(if(c.dt<=date_add(a.dt,27)and c.is_new=1,c.pay_amt ,0)),0)  as D27_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 27,  sum(if(c.dt<=date_add(a.dt,28)and c.is_new=1,c.pay_amt ,0)),0)  as D28_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 28, sum(if(c.dt<=date_add(a.dt,29)and c.is_new=1,c.pay_amt ,0)) ,0) as D29_reg_pay_amt,
if(datediff('${date_var}',a.dt) > 29, sum(if(c.dt<=date_add(a.dt,30)and c.is_new=1,c.pay_amt ,0)) ,0) as D30_reg_pay_amt
from base_user a 
left join 
dim.dim_user_account_view b 
on a.user_id=b.user_id 
left join 
( --  计算内购+订阅收入 区分是否新用户 -----
select  a.dt ,a.user_id,if(a.dt=b.dt ,1,0) as is_new ,sum(a.pay_amt) as pay_amt
from (
select dt,user_id,sum(pay_amt) pay_amt from dwm.dwm_trade_user_order_1d
where dt>=date_add('${date_var}', -30) and dt<=date_add('${date_var}',30) and order_status in (2,5) group by 1,2
union all 
select dt,user_id,sum(pay_amt) pay_amt from dwm.dwm_trade_user_subscribe_1d
where dt>=date_add('${date_var}',-30) and dt<=date_add('${date_var}',30) and status in (1,5) group by 1,2
)  a
 left join 
dim.dim_user_account_view b 
on a.user_id=b.user_id 
group by 1,2,3
) c on c.dt>=a.dt and c.dt<=date_add(a.dt,30) and a.user_id=c.user_id 
group by 1,2,3,4,5,6

),
--  计算消耗


cost as (
select a.dt ,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
sum(c.cost_amt) as cost_amt
from (

select a.dt ,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
-- a.user_id,
b.campaign_id
from base_user a 
inner join 
dim.dim_user_account_view acc 
on a.dt=acc.dt and a.user_id=acc.user_id
left join 
 (
 select dt,user_id,campaign_id from dwd.dwd_ad_bs_ad_match_view 
 where  dt>=date_add('${date_var}', -30) and dt<='${date_var}'and is_valid_report_v3=1 group by  1,2,3)
 b 
on a.dt=b.dt and a.user_id=b.user_id 
 -- where a.user_id in  (13590753,13653843)
group by 1,2,3,4,5,6,7
) a 
left join (-- 
select dt,campaign_id,sum(cost_amt) as cost_amt
from dwm.dwm_ad_advert_place_cost_1d
where  dt>=date_add('${date_var}', -30) and dt<='${date_var}' group by 1,2) c 
on a.dt=c.dt and a.campaign_id=c.campaign_id
group by 1,2,3,4,5,6
) ,



page as (

select 
a.dt,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
count(distinct a.user_id) as request_config_unt ,--  请求配置人数 
sum(recharge_show_cnt)  as recharge_show_cnt,     -- 充值页面展示次数 
sum(pay_cnt)  as pay_cnt,           -- 付费成功次数
-- sum(pay_cnt) / sum(recharge_show_cnt) 付费成功率
sum(recharge_temple_show_cnt)  as recharge_temple_show_cnt, -- 内购模板展示次数
sum(inapp_pay_cnt)  as inapp_pay_cnt, -- 内购成功次数
-- sum(inapp_pay_cnt) /sum(recharge_temple_show_cnt) 内购成功率
sum(subscribe_temple_show_cnt)  as subscribe_temple_show_cnt,-- 订阅模板展示次数
sum(subscribe_pay_cnt)  as subscribe_pay_cnt,
-- sum(subscribe_pay_cnt)/sum(subscribe_temple_show_cnt)  订阅成功率
now() as etl_mt 
from 
base_user a 

left join -- 1.充值页面展示次数 ----
(select dt, monetization_id, audience_id,user_id,count(1) as recharge_show_cnt -- 充值页面展示次数 
from dwm.dwm_trade_user_recharge_show_1d
where dt>=date_add('${date_var}', -30) and dt<='${date_var}' and event_name='recharge_show' 
 group by 1,2,3,4) b 
on a.dt=b.dt and a.monetization_id=b.monetization_id and a.audience_id=b.audience_id and a.user_id=b.user_id 
left join 

(   -- 2.付费成功
select  dt, monetization_id, audience_id,user_id,
count(1) as pay_cnt ,-- 付费成功次数
count(if(sort='inapp',1,null)) as inapp_pay_cnt,-- 内购成功次数
count(if(sort='subscribe',1,null)) as subscribe_pay_cnt-- 订阅成功次数
from dwm.dwm_trade_user_pay_success_1d
where dt>=date_add('${date_var}', -30) and dt<='${date_var}' and scene not in ('third_party_payment')
group by 1,2,3 ,4) c 
on a.dt=c.dt and a.monetization_id=c.monetization_id and a.audience_id=c.audience_id and a.user_id=c.user_id
left join 

-- ---- 3.充值模板展示数据 ---------
(select  dt, monetization_id, audience_id,user_id,
count(if(event_name='recharge_temple_show',1,null)) as recharge_temple_show_cnt,-- 内购模板展示次数
count(if(event_name='subscribe_temple_show',1,null)) as subscribe_temple_show_cnt-- 订阅模板展示次数
from dwm.dwm_trade_user_recharge_subscribe_temple_show_1d
where dt>=date_add('${date_var}', -30) and dt<='${date_var}' group  by 1,2,3,4
) d 
 on a.dt=d.dt and a.monetization_id=d.monetization_id and a.audience_id=d.audience_id and a.user_id=d.user_id
group by 1,2,3,4,5,6
)
,
--  当天订阅的以及30天内续订的人数

sub as (
select a.dt ,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
 count(distinct b.user_id) as sub_unt , --  每天的订阅人数
  count(distinct if(b.renewal_count>=1,b.user_id,null)) as renewal_sub_unt -- 有续订的人数 
from base_user a 
inner join 
(
select dt,user_id,first_subscription ,renewal_count from  `dwd`.`dwd_trade_subscription_user_view`  --  renewal_count 
where  dt>=date_add('${date_var}', -30) and dt<='${date_var}' and first_subscription=1
) b 
on b.dt=a.dt and a.user_id=b.user_id 
 group by 1,2,3,4,5,6
 -- order by 1 ,2,3,4,5,6
) 



select 
a.dt,
a.monetization_id,
a.audience_id,
a.country_code,
a.app_language,
a.app_version,
a.request_config_unt ,--  请求配置人数 
a.recharge_show_cnt,     -- 充值页面展示次数 
a.pay_cnt,           -- 付费成功次数
a.recharge_temple_show_cnt, -- 内购模板展示次数
a.inapp_pay_cnt, -- 内购成功次数
a.subscribe_temple_show_cnt,-- 订阅模板展示次数
a.subscribe_pay_cnt,
b.reg_unt,
b.pay_unt, --  当日付费人数
b.pay_amt, -- 当日收入
b.D0_reg_pay_unt,
b.D0_reg_pay_amt,
b.D1_reg_pay_amt,
b.D2_reg_pay_amt,
b.D3_reg_pay_amt,
b.D4_reg_pay_amt,
b.D5_reg_pay_amt,
b.D6_reg_pay_amt,
b.D7_reg_pay_amt,
b.D8_reg_pay_amt,
b.D9_reg_pay_amt,
b.D10_reg_pay_amt,
b.D11_reg_pay_amt,
b.D12_reg_pay_amt,
b.D13_reg_pay_amt,
b.D14_reg_pay_amt,
b.D15_reg_pay_amt,
b.D16_reg_pay_amt,
b.D17_reg_pay_amt,
b.D18_reg_pay_amt,
b.D19_reg_pay_amt,
b.D20_reg_pay_amt,
b.D21_reg_pay_amt,
b.D22_reg_pay_amt,
b.D23_reg_pay_amt,
b.D24_reg_pay_amt,
b.D25_reg_pay_amt,
b.D26_reg_pay_amt,
b.D27_reg_pay_amt,
b.D28_reg_pay_amt,
b.D29_reg_pay_amt,
b.D30_reg_pay_amt,
c.cost_amt,
d.sub_unt,--  订阅人数
d.renewal_sub_unt , -- 续订的人数
a.etl_mt 
from 
page a 
left join 
pay b 
on a.dt=b.dt and a.monetization_id=b.monetization_id and a.audience_id=b.audience_id and a.country_code= b.country_code and a.app_language=b.app_language and a.app_version=b.app_version
left join cost c
on a.dt=c.dt and a.monetization_id=c.monetization_id and a.audience_id=c.audience_id and a.country_code= c.country_code and a.app_language=c.app_language and a.app_version=c.app_version
left join sub d
on a.dt=d.dt and a.monetization_id=d.monetization_id and a.audience_id=d.audience_id and a.country_code= d.country_code and a.app_language=d.app_language and a.app_version=d.app_version
where a.audience_id is not null -- and a.audience_id !='' 

 



/*


1.需要增加字段的
dwm_trade_user_recharge_show_1d
dwm_trade_user_pay_success_1d	支付流程完成，且款项已成功入账时上报
	


2.需要新开发表
dwm_trade_user_recharge_show_end_1d  充值界面展示完成，页面其他各项数据返回时上报

dwm_trade_user_order_click_1d   点击商品时上报

以下两个事件合并成一个表
dwm_trade_user_subscribe_show_1d 	订阅详情页显示时上报
dwm_trade_user_subscribe_thing_show_1d 	只有在订阅商品完全展示时上报
	



3.特殊情况 dwm_trade_wide_order_create_info_1d 此表包含了以下四个埋点，得看下怎么用

order_show    用户点击商品后，系统触发准备拉起收银台的操作时上报

order_create	"仅iOS端有 用户点击商品后，等待拉起收银台，此时系统状态回调为等待苹果处理中"

order_create_fail	用户操作支付之后，因系统报错致使支付失败，如：商店侧异常、网络错误等
	
order_create_cancel	用户点击商品，已拉起的收银后，主动执行关闭收银台的操作时上报










select * from ads.ads_bi_strategy_conversion_income_1d 
 where dt='2025-07-02' and 
monetization_id=100294 and audience_id=	100007	and country_code='GB' and app_language=	'en' and app_version=	'1.2.3'





/*

with base_user as (
select a.dt,
a.monetization_id,
a.audience_id,
a.user_id,
country_code,
app_language,
app_version
from (
select 
a.dt,
a.monetization_id,
a.audience_id,
a.user_id,
ifnull(cast(parse_json(a.event_extra) -> 'countryCode' as string),'')  as country_code,
ifnull(cast(parse_json(a.event_extra) -> 'language' as string),'')  as app_language,
ifnull(cast(parse_json(a.event_extra) -> 'version' as string),'') as app_version ,
event_time
from 
dwd.dwd_flow_app_audiences_event_view a 
where  dt='2025-07-02'
) a 
qualify row_number()over(partition by dt,
monetization_id,
audience_id,
user_id,
country_code,
app_language,
app_version order by event_time desc )=1 
) 

select count(distinct user_id ) ,count(user_id) from base_user where 
monetization_id=100294 and audience_id=	100007	and country_code='GB' and app_language=	'en' and app_version=	'1.2.3'
and user_id in  (select user_id from dim.dim_user_account_view where dt='2025-07-02') */
-- yanzheng xinyonghushu 

/*
select  a.dt ,count(distinct a.user_id) pay_unt,count(distinct if(a.dt=b.dt ,a.user_id,null)) as d0_reg_pay_amt ,
sum(a.pay_amt) as pay_amt,
sum(if(a.dt=b.dt ,a.pay_amt,0))
from (
select dt,user_id,sum(pay_amt) pay_amt from dwm.dwm_trade_user_order_1d
where dt='2025-07-02' and order_status in (2,5) group by 1,2
union all 
select dt,user_id,sum(pay_amt) pay_amt from dwm.dwm_trade_user_subscribe_1d
where dt='2025-07-02' and status in (1,5) group by 1,2
)  a
 left join 
dim.dim_user_account_view b 
on a.user_id=b.user_id 
where a.user_id in 
(select distinct user_id from base_user where 
monetization_id=100294 and audience_id=	100007	and country_code='GB' and app_language=	'en' and app_version=	'1.2.3')
group by 1



select dt,sum(cost_amt) as cost_amt
from dwm.dwm_ad_advert_place_cost_1d
where  dt='2025-07-02' 
and campaign_id in (

select  campaign_id from dwd.dwd_ad_bs_ad_match_view 
 where  dt='2025-07-02' and is_valid_report_v3=1 
 and user_id in (
select distinct user_id from 
base_user 
where  user_id in  (select user_id from dim.dim_user_account_view where dt='2025-07-02')
 and monetization_id=100294 and audience_id=	100007	and country_code='GB' and app_language=	'en' and app_version=	'1.2.3')
) group by 1



select dt,user_id,first_subscription ,renewal_count from  `dwd`.`dwd_trade_subscription_user_view`  --  renewal_count 
where  dt='2025-07-02'  and first_subscription=1
and user_id in (
select distinct user_id from 
base_user 
where  monetization_id=100294 and audience_id=	100007	and country_code='GB' and app_language=	'en' and app_version=	'1.2.3'
)*/