// Get history of logs for a habit (owner or accepted partner when habit is public)
query "habits/log_history" verb=GET {
  api_group = "habits"
  auth = "user"

  input {
    // Habit id
    int habit_id
  
    date? start_date
    date? end_date
  }

  stack {
    db.get habits {
      field_name = "id"
      field_value = $input.habit_id
    } as $habit
  
    precondition ($habit != null) {
      error_type = "inputerror"
      error = "Habit not found"
    }
  
    conditional {
      if ($habit.user_id == $auth.id) {
        var $allowed {
          value = true
        }
      }
    
      else {
        conditional {
          if ($habit.is_public) {
            db.query accountability_partners {
              where = (($db.accountability_partners.user_id == $auth.id && $db.accountability_partners.partner_id == $habit.user_id) || ($db.accountability_partners.user_id == $habit.user_id && $db.accountability_partners.partner_id == $auth.id)) && $db.accountability_partners.status == "accepted"
              return = {type: "exists"}
            } as $is_partner
          
            precondition ($is_partner) {
              error_type = "accessdenied"
              error = "Not authorized to view this partner's habit logs"
            }
          }
        
          else {
            precondition (false) {
              error_type = "accessdenied"
              error = "Not authorized to view this habit"
            }
          }
        }
      }
    }
  
    conditional {
      if ($input.start_date != null && $input.end_date != null) {
        db.query habit_logs {
          where = $db.habit_logs.habit_id == $input.habit_id && $db.habit_logs.log_date >= $input.start_date && $db.habit_logs.log_date <= $input.end_date
          sort = {habit_logs.log_date: "desc"}
          return = {type: "list"}
        } as $logs
      }
    
      elseif ($input.start_date != null) {
        db.query habit_logs {
          where = $db.habit_logs.habit_id == $input.habit_id && $db.habit_logs.log_date >= $input.start_date
          sort = {habit_logs.log_date: "desc"}
          return = {type: "list"}
        } as $logs
      }
    
      else {
        db.query habit_logs {
          where = $db.habit_logs.habit_id == $input.habit_id
          sort = {habit_logs.log_date: "desc"}
          return = {type: "list"}
        } as $logs
      }
    }
  }

  response = $logs
}