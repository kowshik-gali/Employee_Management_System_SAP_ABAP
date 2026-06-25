*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINI01
*& Description: Process After Input (PAI) Modules
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Module EXIT_COMMAND INPUT
*& Description: Handles Exit icons (Back, Exit, Cancel) without validation
*&---------------------------------------------------------------------*
MODULE exit_command INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'BACK' OR 'CANC'.
      IF gv_locked = abap_true.
        PERFORM dequeue_employee.
      ENDIF.
      LEAVE TO SCREEN 1000.
    WHEN 'EXIT'.
      IF gv_locked = abap_true.
        PERFORM dequeue_employee.
      ENDIF.
      LEAVE PROGRAM.
  ENDCASE.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module USER_COMMAND_1000 INPUT
*& Description: Processes user actions on Initial Screen 1000
*&---------------------------------------------------------------------*
MODULE user_command_1000 INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'ENTER' OR 'EXEC'.
      " Validate that Employee ID is entered
      IF gv_emp_id IS INITIAL.
        MESSAGE e012(zemp_msg). " Mandatory fields are missing.
      ENDIF.

      " Determine execution mode
      IF gv_mode_reg = abap_true.
        gv_action_mode = 'REG'.
        PERFORM process_pre_registration.
      ELSEIF gv_mode_upd = abap_true.
        gv_action_mode = 'UPD'.
        PERFORM process_pre_update.
      ELSEIF gv_mode_del = abap_true.
        gv_action_mode = 'DEL'.
        PERFORM process_pre_delete.
      ENDIF.

      " If all checks pass, transition to Screen 2000
      CALL SCREEN 2000.
  ENDCASE.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module USER_COMMAND_2000 INPUT
*& Description: Processes Save / Delete actions on Detail Screen 2000
*&---------------------------------------------------------------------*
MODULE user_command_2000 INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'SAVE'.
      IF gv_action_mode = 'REG' OR gv_action_mode = 'UPD'.
        PERFORM save_employee_data.
      ELSE.
        MESSAGE e000(zemp_msg) WITH 'Save action not valid in Delete mode.' '' '' ''.
      ENDIF.

    WHEN 'DELETE'.
      IF gv_action_mode = 'DEL'.
        PERFORM delete_employee_data.
      ELSE.
        MESSAGE e000(zemp_msg) WITH 'Delete action only valid in Delete mode.' '' '' ''.
      ENDIF.
  ENDCASE.
ENDMODULE.
