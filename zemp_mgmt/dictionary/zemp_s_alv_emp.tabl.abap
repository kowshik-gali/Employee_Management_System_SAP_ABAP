@EndUserText.label : 'ALV Display Structure for Employee Search'
@AbapCatalog.enhancement.category : #CAN_BE_ENHANCED
define structure zemp_s_alv_emp {
  emp_id      : zde_emp_id;
  first_name  : zde_firstname;
  last_name   : zde_lastname;
  dept_id     : zde_dept_id;
  dept_name   : zde_dept_name;
  location    : zde_location;
  date_joined : zde_date_joined;
  status      : zde_status;
  curr_code   : waers;
  @Semantics.amount.currencyCode : 'zemp_s_alv_emp.curr_code'
  net_salary  : zde_net_salary;
}
