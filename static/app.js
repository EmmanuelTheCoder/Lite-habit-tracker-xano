// ==================== DEBUG ====================
console.log('app.js loaded');

// ==================== CONFIGURATION ====================
const API_BASE = 'https://xn9g-tt4h-4ei5.n7e.xano.io'; // Replace with your actual Xano API base URL
// Map API groups to the canonical API group ids present in this workspace.
const API_GROUPS = {
    auth: `${API_BASE}/api:TsA6PEAM`,      // auth API group (login, signup, auth/me)
    habits: `${API_BASE}/api:ghHFtnDz`,    // habits API group (habit CRUD, logging)
    dashboard: `${API_BASE}/api:5WedCDII`, // dashboard API group (dashboard endpoint)
    default: `${API_BASE}/api:4HrnqaSf`    // default API group (partners, encouragement, achievements)
}; 


// ==================== STATE MANAGEMENT ====================
let appState = {
    authToken: localStorage.getItem('authToken') || null,
    currentUser: null,
    habits: [],
    todayLogs: {},
    partners: [],
    achievements: [],
    currentTab: 'dashboard'
};

// ==================== API COMMUNICATION ====================
async function apiCall(endpoint, method = 'GET', data = null) {
    const options = {
        method,
        headers: {
            'Content-Type': 'application/json',
            ...(appState.authToken && { 'Authorization': `Bearer ${appState.authToken}` })
        }
    };

    if (data && method !== 'GET') {
        options.body = JSON.stringify(data);
    }

    try {
        const response = await fetch(endpoint, options);
        
        if (!response.ok) {
            if (response.status === 401) {
                handleLogout();
                const err401 = new Error('Unauthorized - please log in again');
                err401.status = 401;
                throw err401;
            }

            // Try to parse the error body for debugging and user-friendly messages
            const errorData = await response.json().catch(() => ({}));
            const err = new Error(errorData.message || `HTTP ${response.status}`);
            err.status = response.status;
            err.body = errorData;
            console.error('API error', { endpoint, method, status: response.status, body: errorData });
            throw err;
        }

        return await response.json();
    } catch (error) {
        showToast(error.message, 'error');
        throw error;
    }
}

// ==================== AUTHENTICATION ====================
async function handleSignup(event) {
    event.preventDefault();
    
    const name = document.getElementById('signupName')?.value;
    const email = document.getElementById('signupEmail')?.value;
    const password = document.getElementById('signupPassword')?.value;

    if (!name || !email || !password) {
        showToast('Please fill in all fields', 'error');
        return;
    }

    try {
        const sanitizedEmail = (email || '').trim().toLowerCase();
        console.debug('Signing up with email:', sanitizedEmail);
        const response = await apiCall(`${API_GROUPS.auth}/auth/signup`, 'POST', {
            name,
            email: sanitizedEmail,
            password
        });

        if (response && response.authToken) {
            appState.authToken = response.authToken;
            localStorage.setItem('authToken', response.authToken);
            showToast('Signup successful! You are now logged in.', 'success');
            initializeApp();
        } else {
            console.warn('Signup response missing authToken:', response);
            showToast('Signup failed: unexpected server response', 'error');
        }
    } catch (error) {
        console.error('Signup error:', error, 'status:', error.status, 'body:', error?.body);
        if (error?.body?.message) {
            showToast(error.body.message, 'error');
        } else {
            showToast(error.message || 'Signup failed', 'error');
        }
    }
}

async function handleLogin(event) {
    event.preventDefault();

    const email = document.getElementById('loginEmail')?.value;
    const password = document.getElementById('loginPassword')?.value;

    if (!email || !password) {
        showToast('Please enter email and password', 'error');
        return;
    }

    try {
        const sanitizedEmail = (email || '').trim().toLowerCase();
        console.debug('Logging in with email:', sanitizedEmail);
        const response = await apiCall(`${API_GROUPS.auth}/auth/login`, 'POST', { email: sanitizedEmail, password });

        if (response && response.authToken) {
            appState.authToken = response.authToken;
            localStorage.setItem('authToken', response.authToken);
            showToast('Login successful!', 'success');
            initializeApp();
        } else {
            console.warn('Login response missing authToken:', response);
            showToast('Login failed: unexpected server response', 'error');
        }
    } catch (error) {
        console.error('Login error:', error, 'status:', error.status, 'body:', error?.body);
        // Provide a clearer toast message for common server responses
        if (error?.body?.message) {
            showToast(error.body.message, 'error');
        } else {
            showToast(error.message || 'Login failed', 'error');
        }
    }
}

async function handleLogout() {
    appState.authToken = null;
    appState.currentUser = null;
    appState.habits = [];
    appState.partners = [];
    appState.achievements = [];
    localStorage.removeItem('authToken');
    showToast('Logged out successfully', 'success');
    showAuthSection();
}

async function fetchCurrentUser() {
    try {
        const response = await apiCall(`${API_GROUPS.auth}/auth/me`);
        appState.currentUser = response;
        updateHeaderUser();
        return response;
    } catch (error) {
        console.error('Error fetching current user:', error);
        handleLogout();
    }
}

// ==================== UI INITIALIZATION ====================
function initializeApp() {
    console.log('initializeApp() called');
    setupEventListeners(); // Always set up listeners first
    
    if (!appState.authToken) {
        console.log('No auth token, showing auth section');
        showAuthSection();
        return;
    }

    console.log('Auth token found, hiding auth section and loading dashboard');
    hideAuthSection();
    fetchCurrentUser().then(() => {
        loadDashboard();
    });
}

function showAuthSection() {
    document.getElementById('authSection').style.display = 'flex';
    document.getElementById('appSection').style.display = 'none';
}

function hideAuthSection() {
    document.getElementById('authSection').style.display = 'none';
    document.getElementById('appSection').style.display = 'block';
}

function updateHeaderUser() {
    const userNameElement = document.querySelector('.user-name');
    if (userNameElement && appState.currentUser) {
        userNameElement.textContent = appState.currentUser.name || 'User';
    }
}

// ==================== TAB NAVIGATION ====================
function switchTab(tabName) {
    // Update active tab
    document.querySelectorAll('.nav-tab').forEach(tab => {
        tab.classList.remove('active');
    });
    document.querySelector(`[data-tab="${tabName}"]`).classList.add('active');

    // Update active content
    document.querySelectorAll('.tab-content').forEach(content => {
        content.classList.remove('active');
    });
    document.getElementById(`${tabName}Content`).classList.add('active');

    appState.currentTab = tabName;

    // Load tab-specific data
    switch (tabName) {
        case 'statistics':
            loadStatistics();
            break;
        case 'partners':
            loadPartners();
            break;
        case 'achievements':
            loadAchievements();
            break;
    }
}

// ==================== DASHBOARD ====================
async function loadDashboard() {
    try {
        const dashboardData = await apiCall(`${API_GROUPS.dashboard}/dashboard`);
        appState.habits = dashboardData.habits || [];
        appState.todayLogs = {};

        // Calculate overview stats
        updateOverviewStats(dashboardData);
        renderHabits();

        // Check if all habits completed
        if (dashboardData.habits_completed === dashboardData.total_habits && dashboardData.total_habits > 0) {
            showCelebration('🎉 Amazing! You completed all your habits today!');
        }
    } catch (error) {
        console.error('Error loading dashboard:', error);
    }
}

function updateOverviewStats(data) {
    const active_habits = data.habits.filter(habit => habit.is_active === true).length
    const stats = {
        completed: data.overview.todays_completed_count || 0,
        total: data.overview.total_habits || 0,
        active: active_habits || 0,
        rate: data.overview.total_habits > 0 ? Math.round((data.overview.todays_completed_count / data.overview.total_habits) * 100) : 0,

    };

    document.querySelector('[data-stat="completed"]').textContent = stats.completed;
    document.querySelector('[data-stat="total"]').textContent = stats.total;
    document.querySelector('[data-stat="rate"]').textContent = `${stats.rate}%`;
    document.querySelector('[data-stat="active"]').textContent = stats.active;
}

function renderHabits() {
    const container = document.getElementById('habitsContainer');
    
    if (appState.habits.length === 0) {
        container.innerHTML = '<div class="empty-state"><span class="empty-icon">📋</span><h3>No habits yet</h3><p>Click "Add Habit" to create your first habit!</p></div>';
        return;
    }

    container.innerHTML = appState.habits.map(habit => {
        const isCompleted = appState.todayLogs[habit.id];
        const completionRate = habit.target_days > 0 ? Math.round((habit.completion_rate * 100)) : 0;
        
        return `
            <div class="habit-card ${isCompleted ? 'completed' : ''}" data-habit-id="${habit.id}">
                <div class="habit-header">
                    <div>
                        <h3 class="habit-title">${habit.name}</h3>
                        <span class="habit-category">${habit.category}</span>
                    </div>
                    <span class="habit-icon">${getHabitIcon(habit.category)}</span>
                </div>
                <p class="habit-description">${habit.description || ''}</p>
                <div class="habit-streak">🔥 ${habit.current_streak} day streak</div>
                <div class="habit-checkbox">
                    <input type="checkbox" class="checkbox-input" ${isCompleted ? 'checked' : ''} onchange="toggleHabitLog(${habit.id}, this.checked)">
                    <span>${isCompleted ? 'Completed today' : 'Mark as done'}</span>
                </div>
                <button class="habit-details-btn" onclick="showHabitDetails(${habit.id})" title="View details">📊</button>
            </div>
        `;
    }).join('');
}

async function toggleHabitLog(habitId, isCompleted) {
    try {
        if (isCompleted) {
            await apiCall(`${API_GROUPS.habits}/habits/log`, 'POST', {
                habit_id: habitId,
                log_date: new Date().toISOString().split('T')[0]
            });
            appState.todayLogs[habitId] = true;
            showToast('Great job! Habit logged for today! 🎉', 'success');
        } else {
            // In a real app, you'd have a delete endpoint
            appState.todayLogs[habitId] = false;
        }
        
        await loadDashboard();
    } catch (error) {
        console.error('Error logging habit:', error);
    }
}

// ==================== HABIT MODAL ====================
function openHabitModal(habitId = null) {
    console.log('openHabitModal called with habitId:', habitId);
    const modal = document.getElementById('habitModal');
    if (!modal) {
        console.error('openHabitModal: habitModal element not found');
        return;
    }
    const form = document.getElementById('habitForm');
    
    if (habitId) {
        const habit = appState.habits.find(h => h.id === habitId);
        if (!habit) return;
        
        document.getElementById('habitName').value = habit.name;
        document.getElementById('habitDescription').value = habit.description || '';
        document.getElementById('habitCategory').value = habit.category;
        document.getElementById('habitColor').value = habit.color || '#9333ea';
        const habitTargetDaysEl = document.getElementById('habitTargetDays');
        if (habitTargetDaysEl) {
            habitTargetDaysEl.value = habit.target_days;
        }
        // The input id in HTML is 'reminderTime'
        document.getElementById('reminderTime').value = habit.reminder_time || '08:00';
        
        const publicCheckbox = document.getElementById('habitPublic');
        if (publicCheckbox) publicCheckbox.checked = habit.is_public;
        
        // Mark selected days
        document.querySelectorAll('.day-btn').forEach(btn => {
            btn.classList.remove('active');
        });
        // If backend provides explicit selected_days array, use that to mark days active.
        if (Array.isArray(habit.selected_days) && habit.selected_days.length > 0) {
            habit.selected_days.forEach(d => {
                const dayBtn = document.querySelector(`.day-btn[data-day="${d}"]`);
                if (dayBtn) dayBtn.classList.add('active');
            });
        }
        // Fallback: if only target_days number is provided, mark the first N days as active
        else if (habit.target_days && habit.target_days > 0) {
            for (let i = 0; i < habit.target_days; i++) {
                const dayBtn = document.querySelector(`.day-btn[data-day="${i}"]`);
                if (dayBtn) dayBtn.classList.add('active');
            }
        }
        
        // Update modal title and submit button text safely
        const modalTitleEl = document.querySelector('#habitModal .modal-header h2') || document.getElementById('modalTitle');
        if (modalTitleEl) {
            modalTitleEl.textContent = 'Edit Habit';
        } else {
            console.warn('openHabitModal: modal title element not found');
        }

        const modalSubmitBtn = document.querySelector('#habitModal form button[type="submit"]') || document.querySelector('#habitModal .form-actions .btn-primary') || document.querySelector('#habitModal .modal-footer .btn-primary');
        if (modalSubmitBtn) {
            modalSubmitBtn.textContent = 'Save Changes';
        } else {
            console.warn('openHabitModal: modal submit button not found');
        }
        form.dataset.habitId = habitId;
    } else {
        form.reset();
        // Update modal title and submit button text safely
        const modalTitleEl2 = document.querySelector('#habitModal .modal-header h2') || document.getElementById('modalTitle');
        if (modalTitleEl2) {
            modalTitleEl2.textContent = 'Add New Habit';
        } else {
            console.warn('openHabitModal: modal title element not found (add new)');
        }

        const modalSubmitBtn2 = document.querySelector('#habitModal form button[type="submit"]') || document.querySelector('#habitModal .form-actions .btn-primary') || document.querySelector('#habitModal .modal-footer .btn-primary');
        if (modalSubmitBtn2) {
            modalSubmitBtn2.textContent = 'Create Habit';
        } else {
            console.warn('openHabitModal: modal submit button not found (add new)');
        }
        delete form.dataset.habitId;
        document.querySelectorAll('.day-btn').forEach(btn => btn.classList.remove('active'));
    }
    
    modal.style.display = 'flex';
}

function closeHabitModal() {
    document.getElementById('habitModal').style.display = 'none';
    document.getElementById('habitForm').reset();
}

async function submitHabitForm(event) {
    event.preventDefault();
    
    const form = document.getElementById('habitForm');
    const habitId = form.dataset.habitId;
    
    const habitData = {
        name: document.getElementById('habitName')?.value || '',
        description: document.getElementById('habitDescription')?.value || '',
        category: document.getElementById('habitCategory')?.value || '',
        color: document.getElementById('habitColor')?.value || '#9333ea',
        // derive target days from day selector buttons (count active days)
        target_days: (function() {
            try {
                const active = document.querySelectorAll('.day-btn.active');
                return active ? active.length : 0;
            } catch (err) {
                console.warn('Could not calculate target_days from day buttons, defaulting to 0', err);
                return 0;
            }
        })(),
        // Also include selected_days (indices) for better backend compatibility
        selected_days: (function() {
            try {
                return Array.from(document.querySelectorAll('.day-btn.active')).map(b => parseInt(b.dataset.day));
            } catch (err) {
                return [];
            }
        })(),
        reminder_time: document.getElementById('reminderTime')?.value || '08:00',
        is_public: document.getElementById('habitPublic')?.checked || false
    };

    if (!habitData.name) {
        showToast('Habit name is required', 'error');
        return;
    }

    try {
        if (habitId) {
            await apiCall(`${API_GROUPS.habits}/habits/edit/${habitId}`, 'POST', habitData);
            showToast('Habit updated successfully!', 'success');
        } else {
            await apiCall(`${API_GROUPS.habits}/habits/create`, 'POST', habitData);
            showToast('Habit created successfully!', 'success');
        }
        
        closeHabitModal();
        await loadDashboard();
    } catch (error) {
        console.error('Error saving habit:', error);
    }
}

async function deleteHabit(habitId) {
    if (!confirm('Are you sure you want to delete this habit?')) return;

    try {
        await apiCall(`${API_GROUPS.habits}/habits/delete/${habitId}`, 'DELETE');
        showToast('Habit deleted successfully!', 'success');
        await loadDashboard();
        closeHabitDetailsModal();
    } catch (error) {
        console.error('Error deleting habit:', error);
    }
}

// ==================== HABIT DETAILS ====================
async function showHabitDetails(habitId) {
    const habit = appState.habits.find(h => h.id === habitId);
    if (!habit) return;

    const modal = document.getElementById('habitDetailsModal');
    const content = document.getElementById('habitDetailsContent');

    content.innerHTML = `
        <div class="habit-details">
            <div class="habit-details-header">
                <h3>${habit.name}</h3>
                <span class="habit-icon">${getHabitIcon(habit.category)}</span>
            </div>
            <p class="habit-description">${habit.description || 'No description'}</p>
            <div class="habit-stats">
                <div class="stat">
                    <span class="stat-label">Current Streak</span>
                    <span class="stat-value">🔥 ${habit.current_streak} days</span>
                </div>
                <div class="stat">
                    <span class="stat-label">Completion Rate</span>
                    <span class="stat-value">${Math.round(habit.completion_rate * 100)}%</span>
                </div>
                <div class="stat">
                    <span class="stat-label">Target Days</span>
                    <span class="stat-value">${habit.target_days} days/week</span>
                </div>
            </div>
            <div class="habit-actions">
                <button class="btn btn-primary" onclick="openHabitModal(${habitId})">Edit</button>
                <button class="btn btn-danger" onclick="deleteHabit(${habitId})">Delete</button>
                <button class="btn btn-secondary" onclick="closeHabitDetailsModal()">Close</button>
            </div>
        </div>
    `;

    modal.style.display = 'flex';
}

function closeHabitDetailsModal() {
    document.getElementById('habitDetailsModal').style.display = 'none';
}

// ==================== STATISTICS ====================
async function loadStatistics() {
    try {
        const habitsList = await apiCall(`${API_GROUPS.habits}/habits/stats`);
        const statsContainer = document.getElementById('statisticsContainer');

        if (!habitsList || habitsList.length === 0) {
            statsContainer.innerHTML = '<div class="empty-state"><span class="empty-icon">📊</span><h3>No statistics yet</h3><p>Create habits to see statistics</p></div>';
            return;
        }

        statsContainer.innerHTML = habitsList.map(habit => {
            const completionRate = habit.completion_rate * 100;
            return `
                <div class="statistics-card">
                    <div class="stats-header">
                        <h3 class="stats-title">${habit.name}</h3>
                        <span class="stats-icon">${getHabitIcon(habit.category)}</span>
                    </div>
                    <div class="stats-row">
                        <span class="stats-label">Streak</span>
                        <span class="stats-value">🔥 ${habit.current_streak} days</span>
                    </div>
                    <div class="stats-row">
                        <span class="stats-label">Completion Rate</span>
                        <span class="stats-value">${completionRate.toFixed(1)}%</span>
                    </div>
                    <div class="progress-bar">
                        <div class="progress-fill" style="width: ${completionRate}%"></div>
                    </div>
                    <div class="stats-row">
                        <span class="stats-label">Category</span>
                        <span class="stats-value">${habit.category}</span>
                    </div>
                    <div class="stats-row">
                        <span class="stats-label">Target</span>
                        <span class="stats-value">${habit.target_days} days/week</span>
                    </div>
                </div>
            `;
        }).join('');
    } catch (error) {
        console.error('Error loading statistics:', error);
    }
}

// ==================== PARTNERS ====================
async function loadPartners() {
    try {
        const partnersList = await apiCall(`${API_GROUPS.default}/partners`);
        const partnersContainer = document.getElementById('partnersContainer');

        if (!partnersList || partnersList.length === 0) {
            partnersContainer.innerHTML = '<div class="empty-state"><span class="empty-icon">👥</span><h3>No partners yet</h3><p>Invite friends to track habits together!</p></div>';
            return;
        }

        partnersContainer.innerHTML = partnersList.map(partner => {
            const completionRate = partner.completion_rate * 100;
            return `
                <div class="partner-card">
                    <div class="partner-header">
                        <div class="partner-avatar">${(partner.name || 'U').charAt(0).toUpperCase()}</div>
                        <div>
                            <h3 class="partner-name">${partner.name}</h3>
                            <p class="partner-progress">${completionRate.toFixed(0)}% complete</p>
                        </div>
                    </div>
                    <div class="progress-bar">
                        <div class="progress-fill" style="width: ${completionRate}%"></div>
                    </div>
                    <div class="partner-actions">
                        <button class="btn btn-secondary btn-sm" onclick="sendEncouragement(${partner.id})">💪 Encourage</button>
                        <button class="btn btn-secondary btn-sm" onclick="removePartner(${partner.id})">Remove</button>
                    </div>
                </div>
            `;
        }).join('');
    } catch (error) {
        console.error('Error loading partners:', error);
    }
}

function openInvitePartnerModal() {
    document.getElementById('invitePartnerModal').style.display = 'flex';
}

function closeInvitePartnerModal() {
    document.getElementById('invitePartnerModal').style.display = 'none';
    document.getElementById('partnerEmail').value = '';
}

async function submitInvitePartner(event) {
    event.preventDefault();
    
    const partnerEmail = document.getElementById('partnerEmail').value;
    
    if (!partnerEmail) {
        showToast('Please enter partner email', 'error');
        return;
    }

    try {
        await apiCall(`${API_GROUPS.default}/partners`, 'POST', {
            partner_email: partnerEmail
        });
        showToast('Invitation sent successfully!', 'success');
        closeInvitePartnerModal();
        await loadPartners();
    } catch (error) {
        console.error('Error inviting partner:', error);
    }
}

async function sendEncouragement(partnerId) {
    const message = prompt('Send an encouraging message:');
    if (!message) return;

    try {
        await apiCall(`${API_GROUPS.default}/encouragement`, 'POST', {
            partner_id: partnerId,
            message
        });
        showToast('Encouragement sent!', 'success');
    } catch (error) {
        console.error('Error sending encouragement:', error);
    }
}

async function removePartner(partnerId) {
    if (!confirm('Remove this partner?')) return;

    try {
        // In a real app, implement the delete endpoint
        showToast('Partner removed', 'success');
        await loadPartners();
    } catch (error) {
        console.error('Error removing partner:', error);
    }
}

// ==================== ACHIEVEMENTS ====================
async function loadAchievements() {
    try {
        const achievementsList = await apiCall(`${API_GROUPS.default}/achievements`);
        const achievementsContainer = document.getElementById('achievementsContainer');

        if (!achievementsList || achievementsList.length === 0) {
            achievementsContainer.innerHTML = '<div class="empty-state"><span class="empty-icon">🏆</span><h3>No achievements yet</h3><p>Keep tracking to earn achievements!</p></div>';
            return;
        }

        achievementsContainer.innerHTML = achievementsList.map(achievement => {
            const earned = achievement.earned_at !== null;
            const earnedDate = earned ? new Date(achievement.earned_at).toLocaleDateString() : '';
            
            return `
                <div class="achievement-card ${earned ? 'earned' : ''}">
                    <div class="achievement-icon">${achievement.badge_icon || '🏆'}</div>
                    <h4 class="achievement-name">${achievement.name}</h4>
                    <p class="achievement-date">${earned ? `Earned: ${earnedDate}` : 'Locked'}</p>
                </div>
            `;
        }).join('');
    } catch (error) {
        console.error('Error loading achievements:', error);
    }
}

// ==================== CELEBRATIONS ====================
function showCelebration(message) {
    const celebrationDiv = document.querySelector('.celebration-message');
    if (celebrationDiv) {
        celebrationDiv.style.display = 'block';
        celebrationDiv.querySelector('h2').textContent = message;
    }
}

function hideCelebration() {
    const celebrationDiv = document.querySelector('.celebration-message');
    if (celebrationDiv) {
        celebrationDiv.style.display = 'none';
    }
}

// ==================== NOTIFICATIONS & UI ====================
function showToast(message, type = 'info') {
    const toastContainer = document.createElement('div');
    toastContainer.className = `toast ${type}`;
    toastContainer.textContent = message;
    document.body.appendChild(toastContainer);

    setTimeout(() => {
        toastContainer.remove();
    }, 3000);
}

// ==================== UTILITY FUNCTIONS ====================
function getHabitIcon(category) {
    const icons = {
        'Health': '💪',
        'Fitness': '🏃',
        'Learning': '📚',
        'Productivity': '⚡',
        'Mindfulness': '🧘',
        'Social': '👥',
        'Creative': '🎨',
        'Other': '⭐'
    };
    return icons[category] || '⭐';
}

// ==================== EVENT LISTENERS ====================
function setupEventListeners() {
    console.log('setupEventListeners() called');
    
    // Auth form - attach submit handlers
    const loginForm = document.getElementById('loginForm');
    const signupForm = document.getElementById('signupForm');
    const toggleSignup = document.getElementById('toggleSignup');
    const toggleLogin = document.getElementById('toggleLogin');
    
    console.log('Form elements found:');
    console.log('  loginForm:', !!loginForm, loginForm?.tagName, loginForm?.className);
    console.log('  signupForm:', !!signupForm, signupForm?.tagName, signupForm?.className);
    console.log('  toggleSignup:', !!toggleSignup, toggleSignup?.tagName);
    console.log('  toggleLogin:', !!toggleLogin, toggleLogin?.tagName);
    
    if (loginForm) {
        loginForm.addEventListener('submit', (e) => {
            console.log('*** LOGIN FORM SUBMITTED ***');
            e.preventDefault();
            handleLogin(e);
        });
        console.log('Login submit handler attached');
    } else {
        console.error('*** ERROR: loginForm element not found! ***');
    }
    
    if (signupForm) {
        signupForm.addEventListener('submit', (e) => {
            console.log('*** SIGNUP FORM SUBMITTED ***');
            e.preventDefault();
            handleSignup(e);
        });
        console.log('Signup submit handler attached');
    } else {
        console.error('*** ERROR: signupForm element not found! ***');
    }

    // Auth toggle buttons - switch between login and signup forms
    if (toggleSignup) {
        toggleSignup.addEventListener('click', (e) => {
            console.log('*** toggleSignup button clicked ***');
            e.preventDefault();
            const lf = document.getElementById('loginForm');
            const sf = document.getElementById('signupForm');
            if (lf) lf.style.display = 'none';
            if (sf) sf.style.display = 'block';
        });
        console.log('toggleSignup handler attached');
    } else {
        console.error('*** ERROR: toggleSignup button not found! ***');
    }
    
    if (toggleLogin) {
        toggleLogin.addEventListener('click', (e) => {
            console.log('*** toggleLogin button clicked ***');
            e.preventDefault();
            const sf = document.getElementById('signupForm');
            const lf = document.getElementById('loginForm');
            if (sf) sf.style.display = 'none';
            if (lf) lf.style.display = 'block';
        });
        console.log('toggleLogin handler attached');
    } else {
        console.error('*** ERROR: toggleLogin button not found! ***');
    }

    // Navigation tabs
    document.querySelectorAll('.nav-tab').forEach(tab => {
        tab.addEventListener('click', () => {
            const tabName = tab.dataset.tab;
            switchTab(tabName);
        });
    });

    // Habit modal
    document.getElementById('habitForm')?.addEventListener('submit', submitHabitForm);
    document.getElementById('habitModalClose')?.addEventListener('click', closeHabitModal);
    document.getElementById('habitDetailsModalClose')?.addEventListener('click', closeHabitDetailsModal);

    // Partner modal
    document.getElementById('invitePartnerForm')?.addEventListener('submit', submitInvitePartner);
    document.getElementById('invitePartnerModalClose')?.addEventListener('click', closeInvitePartnerModal);

    // Logout
    document.getElementById('logoutBtn')?.addEventListener('click', handleLogout);

    // Day selector
    document.querySelectorAll('.day-btn').forEach(btn => {
        btn.addEventListener('click', function() {
            this.classList.toggle('active');
        });
    });

    // Modal close on background click
    document.querySelectorAll('.modal').forEach(modal => {
        modal.addEventListener('click', (e) => {
            if (e.target === modal) {
                modal.style.display = 'none';
            }
        });
    });

    // Add Habit button
    document.getElementById('addHabitBtn')?.addEventListener('click', () => openHabitModal());
    document.getElementById('invitePartnerBtn')?.addEventListener('click', openInvitePartnerModal);
}

// ==================== INITIALIZATION ====================
document.addEventListener('DOMContentLoaded', () => {
    console.log('DOMContentLoaded event fired');
    console.log('authToken:', appState.authToken);
    
    // Show login form by default, hide signup
    const loginForm = document.getElementById('loginForm');
    const signupForm = document.getElementById('signupForm');
    if (loginForm) loginForm.style.display = 'block';
    if (signupForm) signupForm.style.display = 'none';
    
    initializeApp();
});
