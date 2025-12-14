// Create or update a habit log for a date (owner only)
query "habits/log" verb=POST {
  api_group = "habits"
  auth = "user"

  input {
    // Habit id
    int habit_id
  
    date? log_date
    bool? completed?=true
    text? notes? filters=trim
    enum? mood? {
      values = ["very_happy", "happy", "neutral", "sad", "very_sad"]
    }
  }

  stack {
    var $log_date {
      value = $input.log_date? $input.log_date : (now|format_timestamp:"Y-m-d")
    }
  
    db.get habits {
      field_name = "id"
      field_value = $input.habit_id
    } as $habit
  
    precondition ($habit != null && $habit.user_id == $auth.id) {
      error_type = "accessdenied"
      error = "Not authorized to log this habit"
    }
  
    db.query habit_logs {
      where = $db.habit_logs.habit_id == $input.habit_id && $db.habit_logs.log_date == $input.log_date
      return = {type: "list"}
    } as $existing_logs
  
    conditional {
      if (($existing_logs|count) > 0) {
        var $existing {
          value = $existing_logs|first
        }
      
        db.edit habit_logs {
          field_name = "id"
          field_value = $existing.id
          data = {
            completed: $input.completed
            notes    : $input.notes? $input.notes : $existing.notes
            mood     : $input.mood? $input.mood : $existing.mood
          }
        } as $log
      }
    
      else {
        db.add habit_logs {
          data = {
            habit_id  : $input.habit_id
            user_id   : $auth.id
            log_date  : $input.log_date
            completed : $input.completed
            notes     : $input.notes
            mood      : $input.mood
            created_at: "now"
          }
        } as $log
      }
    }
  
    conditional {
      if ($log.completed) {
        function.run "habits/calc_streak" {
          input = {habit_id: $input.habit_id, user_id: $auth.id}
        } as $streak
      
        function.run "achievements/check_and_award" {
          input = {
            user_id : $auth.id
            habit_id: $input.habit_id
            streak  : $streak.current_streak
          }
        } as $award_result
      }
    }
  }

  response = $log
}