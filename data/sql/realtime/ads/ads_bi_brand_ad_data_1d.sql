


  insert overwrite  ads.`ads_bi_brand_ad_data_1d`   partition(dt='${date_var}')
with brand_ad as  (-- 要先去重

select dt,event_name,user_id,
       cast(parse_json(event_extra) -> 'brand_ad_id' as int ) as brand_ad_id,
        cast(parse_json(event_extra) -> 'reel_id' as int ) as short_play_code
from (

   select a.dt, 
       a.event_name,
       a.user_id,
         a.event_extra 
 from dwd.dwd_flow_app_event_all_view  a 
where a.dt='${date_var}'
and a.event_name in ('brand_ad_impression','brand_ad_click') 
 
 -- 事件id相同的数据保留当天上报的第一条 数据去重的排序
qualify row_number()over(partition by a.dt,a.event_id,a.event_name order by a.server_time desc ) =1
) b  
)
 
select im.dt,
       im.brand_ad_id,
	   im.short_play_code,
	   sum(im.impression_cnt) as impression_cnt,
	   bitmap_agg(im.user_id) as impression_unt,
	     sum(cl.click_cnt) as click_cnt,
	   bitmap_agg(cl.user_id) as click_unt,
	
       now() as etl_tm
from (--  曝光-----------
select     a.dt,
          a.user_id,
		  brand_ad_id,
           short_play_code,
           count(1) as impression_cnt
    from brand_ad a   
 where    event_name ='brand_ad_impression' and short_play_code is not null  and brand_ad_id is not null 
 group  by 1,2,3,4
 )  im 
 left join 
 ( -- --------点击-------------------
 select     a.dt,
          a.user_id,
		    brand_ad_id,
           short_play_code,
           count(1) as click_cnt
    from brand_ad a   
 where event_name ='brand_ad_click'  and short_play_code is not null  and brand_ad_id is not null 
 group  by 1,2,3,4
 ) cl 
 on im.dt=cl.dt and im.brand_ad_id=cl.brand_ad_id and  im.user_id=cl.user_id and im.short_play_code=cl.short_play_code
 group by 1,2,3
  ;