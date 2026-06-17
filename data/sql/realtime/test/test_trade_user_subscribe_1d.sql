insert overwrite test.test_trade_user_subscribe_1d partition(dt='${date_var}')
select '${date_var}', '${date_var}', date_diff('minute', now(), '${date_var}'), 'TH', 'iOS', 3, '${date_var}';