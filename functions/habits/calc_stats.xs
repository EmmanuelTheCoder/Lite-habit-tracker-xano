// Calculate habit stats over a period (completion rate and current streak)
function "habits/calc_stats" {
  input {
    // Habit id
    int habit_id
  
    // User id
    int user_id
  
    // Days to compute stats over
    int? period_days?=30
  }

  stack {
    var $ms_window {
      value = $input.period_days
    }
  
    math.mul $ms_window {
      value = 86400000
    }
  
    var $period_start_ts {
      value = now
    }
  
    var $neg_ms {
      value = $ms_window
    }
  
    math.mul $neg_ms {
      value = -1
    }
  
    math.add $period_start_ts {
      value = $neg_ms
    }
  
    var $period_start {
      value = $period_start_ts|format_timestamp:"Y-m-d"
    }
  
    db.query habit_logs {
      where = $db.habit_logs.habit_id == $input.habit_id && $db.habit_logs.user_id == $input.user_id && $db.habit_logs.log_date >= $period_start
      return = {type: "list"}
    } as $logs
  
    var $total_completions {
      value = $logs
        |filter:"return $this.completed == true;"
        |count
    }
  
    var $completion_rate {
      value = ($total_completions / $input.period_days) * 100
    }
  
    function.run "habits/calc_streak" {
      input = {habit_id: $input.habit_id, user_id: $input.user_id}
    } as $streak_result
  }

  response = {
    total_completions      : $total_completions
    completion_rate_percent: $completion_rate
    current_streak         : $streak_result.current_streak
  }
}