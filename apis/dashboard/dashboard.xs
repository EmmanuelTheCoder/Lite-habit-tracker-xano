// Return today's habits and user overview stats
query dashboard verb=GET {
  api_group = "dashboard"
  auth = "user"

  input {
  }

  stack {
    var $today_date {
      value = now|format_timestamp:"Y-m-d"
    }
  
    var $today_weekday {
      value = now|format_timestamp:"w"
    }
  
    db.query habits {
      where = $db.habits.user_id == $auth.id && $db.habits.is_active
      sort = {habits.created_at: "asc"}
      return = {type: "list"}
    } as $habits
  
    var $today_habits {
      value = []
    }
  
    var $total_habits {
      value = $habits|count
    }
  
    var $todays_due_count {
      value = 0
    }
  
    var $todays_completed_count {
      value = 0
    }
  
    foreach ($habits) {
      each as $h {
        var $due {
          value = false
        }
      
        conditional {
          if ($h.frequency == "daily") {
            var.update $due {
              value = true
            }
          }
        
          elseif ($h.target_days != null && ($h.target_days|count) > 0) {
            array.has ($h.target_days) if ($this == $today_weekday) as $is_today
            conditional {
              if ($is_today) {
                var.update $due {
                  value = true
                }
              }
            }
          }
        }
      
        conditional {
          if ($due) {
            math.add $todays_due_count {
              value = 1
            }
          
            db.query habit_logs {
              where = $db.habit_logs.habit_id == $h.id && $db.habit_logs.log_date == $today_date
              return = {type: "list"}
            } as $today_log
          
            var $completed_today {
              value = false
            }
          
            conditional {
              if (($today_log|count) > 0 && ($today_log|first) .completed == true) {
                var.update $completed_today {
                  value = true
                }
              
                math.add $todays_completed_count {
                  value = 1
                }
              }
            }
          
            array.push $today_habits {
              value = {
                habit          : $h
                due_today      : $due
                completed_today: $completed_today
                today_log      : ($today_log|count) > 0 ? ($today_log|first) : null
              }
            }
          }
        }
      }
    }
  
    var $overview {
      value = {
        total_habits          : $total_habits
        todays_due_count      : $todays_due_count
        todays_completed_count: $todays_completed_count
      }
    }
  }

  response = {
    habits  : $habits
    today   : $today_habits
    overview: $overview
  }
}