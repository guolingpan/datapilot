insert into  ads.ads_personalize_content_meta_all
select 
user_id                    
,sex                        
,language_code              
,country_code               
,platform                   
,create_time                
,device_model               
,is_pay_user                
,subscrible_type            
,subscribe_end_tm           
,is_online                  
,campaign_short_play_code   
,doudi_short_play_code      
,pay_total_cnt              
,pay_total_amt              
,max_pay_amt                
,login_total_cnt            
,active_day_total_cnt       
,fst_pay_amt                
,lst_pay_amt                
,short_play_code     
,dt       
,etl_tm  
from ads.ads_personalize_content_meta_1d
where dt =  '${date_var}';


                   
