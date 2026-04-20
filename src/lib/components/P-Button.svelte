<script lang="ts">
	interface Props {
		children?: any;
		onclick?: () => void;
		type?: 'button' | 'submit' | 'reset';
		variant?: 'primary' | 'secondary' | 'wire';
		fullWidth?: boolean;
		disabled?: boolean;
		class?: string;
	}

	let { 
		children, 
		onclick, 
		type = 'button', 
		variant = 'primary', 
		fullWidth = false,
		disabled = false,
		class: className = ''
	}: Props = $props();

	// Map variants to prototype classes
	const variantClasses = {
		primary: 'wire-btn',
		secondary: 'btn btn-black',
		wire: 'btn'
	};
</script>

<button 
	{type} 
	{onclick} 
	{disabled}
	class="{variantClasses[variant]} {fullWidth ? 'w-full' : ''} {className} disabled:opacity-50 disabled:cursor-not-allowed"
>
	{@render children?.()}
</button>

<style>
	/* Styles are now central in app.css to match prototype exactly */
</style>
