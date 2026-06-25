*&---------------------------------------------------------------------*
*& Report ZEMP_SEARCH_ALV_REPORT
*&---------------------------------------------------------------------*
*& Description: Multi-Criteria Employee Search & OO ALV Report
*& Package:     ZEMP_MGMT
*& T-Code:      ZEMP_SEARCH
*& Target:      SAP NetWeaver 7.5 / S/4HANA
*&---------------------------------------------------------------------*
REPORT zemp_search_alv_report MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       TABLES DECLARATION (For Selection Screen Links)
*----------------------------------------------------------------------*
TABLES: zemp_master.

*----------------------------------------------------------------------*
*       CLASS lcl_employee_search DEFINITION
*----------------------------------------------------------------------*
CLASS lcl_employee_search DEFINITION FINAL.
  PUBLIC SECTION.
    " Type definition for selection table ranges
    TYPES: tt_empid  TYPE RANGE OF zemp_master-emp_id,
           tt_deptid TYPE RANGE OF zemp_master-dept_id,
           tt_date   TYPE RANGE OF zemp_master-date_joined,
           tt_stat   TYPE RANGE OF zemp_master-status.

    METHODS:
      get_data IMPORTING it_empid  TYPE tt_empid
                         it_deptid TYPE tt_deptid
                         it_date   TYPE tt_date
                         it_stat   TYPE tt_stat,
      display_alv.

  PRIVATE SECTION.
    " Internal table matching our DDIC ALV Structure ZEMP_S_ALV_EMP
    DATA: mt_alv_data TYPE TABLE OF zemp_s_alv_emp.
ENDCLASS.

*----------------------------------------------------------------------*
*       CLASS lcl_employee_search IMPLEMENTATION
*----------------------------------------------------------------------*
CLASS lcl_employee_search IMPLEMENTATION.

  METHOD get_data.
    " Modern Open SQL 3-Table Join adhering to S/4HANA pushdown principles
    SELECT m~emp_id,
           m~first_name,
           m~last_name,
           m~dept_id,
           d~dept_name,
           d~location,
           m~date_joined,
           m~status,
           s~curr_code,
           s~net_salary
      FROM zemp_master AS m
      INNER JOIN zemp_dept AS d
        ON m~dept_id = d~dept_id
      LEFT OUTER JOIN zemp_salary AS s
        ON m~emp_id = s~emp_id
      WHERE m~emp_id      IN @it_empid
        AND m~dept_id     IN @it_deptid
        AND m~date_joined IN @it_date
        AND m~status      IN @it_stat
      INTO TABLE @mt_alv_data.

    IF sy-subrc <> 0.
      " No employee records found matching selection.
      MESSAGE i010(zemp_msg).
    ENDIF.
  ENDMETHOD.

  METHOD display_alv.
    IF mt_alv_data IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        " Instantiate ALV table factory using inline declaration
        cl_salv_table=>factory(
          IMPORTING
            r_salv_table = DATA(lo_salv_table)
          CHANGING
            t_table      = mt_alv_data ).

        " 1. Enable standard ALV functions (Filter, Sort, Export to Excel)
        DATA(lo_functions) = lo_salv_table->get_functions( ).
        lo_functions->set_all( abap_true ).

        " 2. Configure display settings (Zebra striping & Report Header)
        DATA(lo_display) = lo_salv_table->get_display_settings( ).
        lo_display->set_striped_pattern( abap_true ).
        lo_display->set_list_header( 'Employee Search & Consolidated Report' ).

        " 3. Optimize column widths
        DATA(lo_columns) = lo_salv_table->get_columns( ).
        lo_columns->set_optimize( abap_true ).

        " 4. Configure specific column attributes (Currency binding for Net Salary)
        DATA(lo_column) = CAST cl_salv_column_table( lo_columns->get_column( 'NET_SALARY' ) ).
        lo_column->set_currency_column( 'CURR_CODE' ).

        " Display the fully configured ALV Grid
        lo_salv_table->display( ).

      CATCH cx_salv_msg INTO DATA(lx_salv_msg).
        MESSAGE lx_salv_msg->get_text( ) TYPE 'E'.
      CATCH cx_salv_not_found INTO DATA(lx_not_found).
        MESSAGE lx_not_found->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
*       SELECTION-SCREEN DEFINITION
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_empid  FOR zemp_master-emp_id,
                  s_deptid FOR zemp_master-dept_id,
                  s_date   FOR zemp_master-date_joined,
                  s_stat   FOR zemp_master-status.
SELECTION-SCREEN END OF BLOCK b1.

*----------------------------------------------------------------------*
*       INITIALIZATION
*----------------------------------------------------------------------*
INITIALIZATION.
  " Default status to Active ('A') upon initial load
  s_stat-sign   = 'I'.
  s_stat-option = 'EQ'.
  s_stat-low    = 'A'.
  APPEND s_stat TO s_stat.

*----------------------------------------------------------------------*
*       START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  " Instantiate local search manager class
  DATA(lo_search_manager) = NEW lcl_employee_search( ).

  " Retrieve data from database based on selection screen ranges
  lo_search_manager->get_data( it_empid  = s_empid[]
                               it_deptid = s_deptid[]
                               it_date   = s_date[]
                               it_stat   = s_stat[] ).

  " Render ALV Grid
  lo_search_manager->display_alv( ).
