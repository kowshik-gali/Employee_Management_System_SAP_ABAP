@EndUserText.label : 'Smart Form Interface Structure for Payslip'
@AbapCatalog.enhancement.category : #CAN_BE_ENHANCED
define structure zemp_s_payslip {
  emp_id      : zde_emp_id;
  full_name   : char80;
  dept_name   : zde_dept_name;
  cost_center : zde_cost_center;
  pay_period  : char20;
  curr_code   : waers;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  basic_pay   : zde_basic_pay;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  allowances  : zde_allowances;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  deductions  : zde_deductions;
  @Semantics.amount.currencyCode : 'zemp_s_payslip.curr_code'
  net_salary  : zde_net_salary;
}
