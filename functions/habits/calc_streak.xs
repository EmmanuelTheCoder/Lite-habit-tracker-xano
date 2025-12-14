// Calculate current consecutive-day streak for a user's habit
function "habits/calc_streak" {
  input {
    // Habit id to calculate streak for
    int habit_id
  
    // User id who owns the habit
    int user_id
  
    // Maximum lookback window in days
    int? max_days?=365
  }

  stack {
    // Today's date string
    var $today_date {
      value = now|format_timestamp:"Y-m-d"
    }
  
    db.query habit_logs {
      where = $db.habit_logs.habit_id == $input.habit_id && $db.habit_logs.user_id == $input.user_id && $db.habit_logs.completed
      sort = {habit_logs.log_date: "desc"}
      return = {type: "list"}
    } as $logs
  
    var $log_dates {
      value = []
    }
  
    foreach ($logs) {
      each as $l {
        array.push $log_dates {
          value = $l.log_date
        }
      }
    }
  
    var $streak {
      value = 0
    }
  
    var $cursor_date {
      value = $today_date
    }
  
    while (`true`) {
      each {
        array.has ($log_dates) if ($this == $cursor_date) as $present
        conditional {
          if ($present) {
            math.add $streak {
              value = 1
            }
          
            var.update $cursor_date {
              value = ($cursor_date|parse_timestamp:"Y-m-d"|add_ms_to_timestamp:-86400000)|format_timestamp:"Y-m-d"
            }
          }
        
          else {
            return {
              value = {current_streak: $streak}
            }
          }
        }
      }
    }
  }

  response = {current_streak: $streak}
}