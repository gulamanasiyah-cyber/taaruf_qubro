$routes = "c:\Users\maula\Documents\Personal Files\programming\personal\pdkt\src\routes"
$appGroup = "$routes\(app)"

# Create (app) group
New-Item -ItemType Directory -Path $appGroup -Force

# Move user-facing directories
$targets = @("catalog", "matches", "onboarding", "profile", "login", "register")
foreach ($t in $targets) {
    if (Test-Path "$routes\$t") {
        Move-Item -Path "$routes\$t" -Destination $appGroup -Force
    }
}

# Move root +page.svelte
if (Test-Path "$routes\+page.svelte") {
    Move-Item -Path "$routes\+page.svelte" -Destination $appGroup -Force
}

# Create (app) layout
$appLayout = @"
<script lang="ts">
	let { children } = $props();
</script>

<div class="canvas-wrapper">
	<main class="main-container grainy-bg">
		<!-- Global Background Gradient Overlay -->
		<div class="absolute inset-0 bg-gradient-to-b from-brand-purple/20 via-brand-pink/10 to-white -z-10 bg-fixed"></div>
		
		<div class="page-content flex flex-col flex-1 w-full">
			{@render children()}
		</div>
	</main>
</div>

<style>
	.canvas-wrapper {
		min-height: 100dvh;
		width: 100%;
		background-color: #f1f5f9;
		display: flex;
		align-items: center;
		justify-content: center;
	}

	.main-container {
		width: 100%;
		max-width: 400px;
		background: white;
		min-height: 100dvh;
		display: flex;
		flex-direction: column;
		position: relative;
		overflow-x: hidden;
		box-shadow: 0 0 100px rgba(30, 46, 95, 0.05);
		border-left: 2px solid #1E293B;
		border-right: 2px solid #1E293B;
	}

	.grainy-bg {
		position: relative;
	}

	.grainy-bg::before {
		content: "";
		position: absolute;
		inset: 0;
		width: 100%;
		height: 100%;
		opacity: 0.15;
		pointer-events: none;
		background-image: url("data:image/svg+xml,%3Csvg viewBox='0 0 200 200' xmlns='http://www.w3.org/2000/svg'%3E%3Cfilter id='noiseFilter'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.65' numOctaves='3' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23noiseFilter)'/%3E%3C/svg%3E");
		z-index: 50;
	}
</style>
"@
Set-Content -Path "$appGroup\+layout.svelte" -Value $appLayout

# Update root layout to be a simple wrapper
$rootLayout = @"
<script lang="ts">
	import '../app.css';
	let { children } = $props();
</script>

<svelte:head>
	<script src="https://unpkg.com/@phosphor-icons/web"></script>
</svelte:head>

{@render children()}
"@
Set-Content -Path "$routes\+layout.svelte" -Value $rootLayout
