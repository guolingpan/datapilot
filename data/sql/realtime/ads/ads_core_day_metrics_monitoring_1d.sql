

delete from ads.ads_core_day_metrics_monitoring_1d where dt = '${date_var}';
--新增arpu监控
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,platform,country_code,new_all_income,new_unt,new_arpu,etl_tm
)
select 
   '${date_var}' dt
   ,platform
   ,country_code
   ,sum(new_all_income)                                    new_all_income
   ,bitmap_union_count(new_unt)                            new_unt
   ,ifnull(sum(new_all_income)/bitmap_union_count(new_unt),0)        new_arpu
   ,now()            
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and platform in (1,2) and country_code is not null
group by 1,2,3
;



--arpu天
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,platform,all_income,dau,arpu,etl_tm
)
select 
   '${date_var}' dt
   ,platform

   ,sum(all_income)                              all_income
   ,bitmap_union_count(dau)                      dau
   ,ifnull(sum(all_income)/bitmap_union_count(dau),0)      arpu              
   ,now()    
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and platform in (1,2)
group by 1,2;

--arpu天分国家
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,country_code,all_income,dau,arpu,etl_tm
)
select 
  '${date_var}' dt
  ,country_code
  
  ,sum(all_income)                              all_income
  ,bitmap_union_count(dau)                      dau
  ,ifnull(sum(all_income)/bitmap_union_count(dau),0)      arpu     
  ,now()             
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and country_code is not null
group by 1,2;

--新增ARPU版本
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,app_version,new_all_income,new_unt,new_arpu,etl_tm
)
select 
   '${date_var}' dt
   ,app_version
   ,sum(new_all_income)                                            new_all_income
   ,bitmap_union_count(new_unt)                                    new_unt
   ,ifnull(sum(new_all_income)/bitmap_union_count(new_unt),0)      new_arpu            
   ,now()      
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and app_version is not null
group by 1,2;



--新增ARPU国家

insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,country_code,new_all_income,new_unt,new_arpu,etl_tm
)
select 
   '${date_var}' dt
   ,country_code
   ,sum(new_all_income)                                            new_all_income
   ,bitmap_union_count(new_unt)                                    new_unt
   ,ifnull(sum(new_all_income)/bitmap_union_count(new_unt),0)      new_arpu            
   ,now()      
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and country_code is not null
group by 1,2;






--分端-付费面板转化率
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,platform,order_create_cnt,recharge_show_cnt,pay_conversion_rate,etl_tm
)
select 
  '${date_var}' dt
  ,platform
  
  ,sum(order_create_cnt)                                       order_create_cnt
  ,sum(recharge_show_cnt)                                      recharge_show_cnt
  ,ifnull(sum(order_create_cnt)/sum(recharge_show_cnt),0)      pay_conversion_rate     
  ,now()             
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and platform in (1,2)
group by 1,2;



--新增付费率
insert into ads.ads_core_day_metrics_monitoring_1d
(
   dt,country_code,new_unt,new_pay_unt,pay_rate,etl_tm
)
select 
   '${date_var}' dt
   ,country_code

   ,bitmap_union_count(new_unt)                            new_unt
   ,bitmap_union_count(new_pay_unt)                                    new_pay_unt
   ,ifnull(bitmap_union_count(new_pay_unt)/bitmap_union_count(new_unt),0)        pay_rate       
  
   ,now()            
from ads.ads_core_day_metrics_monitoring_1d_mid
where dt = '${date_var}' and country_code is not null
group by 1,2
;



insert overwrite ads.ads_core_day_metrics_monitoring_1d partition(dt = '${date_var}')
select 
dt                  ,
platform            ,
country_code        ,
app_version         ,
max(new_all_income      ) new_all_income      ,
max(new_unt             ) new_unt             ,
max(new_arpu            ) new_arpu            ,
max(new_pay_unt         ) new_pay_unt         ,
max(pay_rate            ) pay_rate            ,
max(all_income          ) all_income          ,
max(dau                 ) dau                 ,
max(arpu                ) arpu                ,
max(recharge_show_cnt   ) recharge_show_cnt   ,
max(order_create_cnt    ) order_create_cnt    ,
max(pay_conversion_rate ) pay_conversion_rate ,
max(etl_tm              ) etl_tm              
from ads.ads_core_day_metrics_monitoring_1d
where dt =  '${date_var}'
group by 1,2,3,4